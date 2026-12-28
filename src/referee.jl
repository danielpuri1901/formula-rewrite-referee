# The referee. A rewrite is text. It is checked, compiled once, and run on Float64 and on BigFloat.
using Random

# Allowed operations and their argument counts.
const OPS = Dict{Symbol,Tuple{Function,Any}}(
    :+ => (+, 1:64), :- => (-, 1:2), :* => (*, 2:64), :/ => (/, 2), :^ => (^, 2),
    :sqrt => (sqrt, 1), :cbrt => (cbrt, 1), :exp => (exp, 1), :expm1 => (expm1, 1), :exp2 => (exp2, 1),
    :log => (log, 1), :log1p => (log1p, 1), :log2 => (log2, 1), :log10 => (log10, 1),
    :sin => (sin, 1), :cos => (cos, 1), :tan => (tan, 1), :asin => (asin, 1), :acos => (acos, 1), :atan => (atan, 1:2),
    :sinh => (sinh, 1), :cosh => (cosh, 1), :tanh => (tanh, 1), :asinh => (asinh, 1), :acosh => (acosh, 1), :atanh => (atanh, 1),
    :hypot => (hypot, 2:3), :fma => (fma, 3), :abs => (abs, 1), :min => (min, 2:64), :max => (max, 2:64), :copysign => (copysign, 2))
const COMPARE = Dict(:< => <, :(<=) => <=, :> => >, :>= => >=, :(==) => ==, :!= => !=)
const CONSTANTS = Dict(:pi => π, :ℯ => ℯ, :Inf => Inf)

struct Rejected <: Exception
    why::String
end

# A domain error means "not defined here".
defined(f, a...) = try f(a...) catch e; e isa DomainError || rethrow(); oftype(float(first(a)), NaN) end

# Rebuild the tree from allowed parts only. Function objects go into the new tree, never names from the text.
# Literal rule: a numeric literal means the Float64 nearest to the written text, exactly, in both arithmetics.
function rebuild(x, vars, kind, conditions, literals)
    num(y) = rebuild(y, vars, :num, conditions, literals)
    bool(y) = rebuild(y, vars, :bool, conditions, literals)
    if x isa Union{Int,Int128,BigInt,Float64} && kind == :num
        v = Float64(x)
        push!(literals, v)
        return Expr(:call, :__T, v)
    elseif x isa Symbol && kind == :num
        x in vars && return x
        haskey(CONSTANTS, x) && return Expr(:call, :__T, CONSTANTS[x])
        throw(Rejected("unknown name $x"))
    elseif x isa Expr && x.head == :block
        parts = filter(a -> !(a isa LineNumberNode), x.args)
        length(parts) == 1 && return rebuild(parts[1], vars, kind, conditions, literals)
        throw(Rejected("more than one statement"))
    elseif x isa Expr && x.head in (:if, :elseif) && length(x.args) == 3 && kind == :num
        return Expr(:if, bool(x.args[1]), num(x.args[2]), num(x.args[3]))
    elseif x isa Expr && x.head in (:&&, :||) && kind == :bool
        return Expr(x.head, bool(x.args[1]), bool(x.args[2]))
    elseif x isa Expr && x.head == :comparison && kind == :bool
        a = x.args
        parts = [bool(Expr(:call, a[i+1], a[i], a[i+2])) for i in 1:2:length(a)-2]
        return foldl((l, r) -> Expr(:&&, l, r), parts)
    elseif x isa Expr && x.head == :call && x.args[1] isa Symbol
        op, args = x.args[1], x.args[2:end]
        if kind == :bool
            op == :! && length(args) == 1 && return Expr(:call, !, bool(args[1]))
            haskey(COMPARE, op) && length(args) == 2 || throw(Rejected("not a condition: $op"))
            c = Expr(:call, COMPARE[op], num(args[1]), num(args[2]))
            push!(conditions, c)
            return c
        end
        haskey(OPS, op) || throw(Rejected("operation not allowed: $op"))
        f, n = OPS[op]
        length(args) in n || throw(Rejected("wrong number of arguments for $op"))
        return Expr(:call, defined, f, map(num, args)...)
    end
    throw(Rejected("syntax not allowed: $(x isa Expr ? x.head : typeof(x))"))
end

struct Formula
    f::Function                  # f(T, x1, x2, ...)
    conditions::Vector{Function} # each branch condition, c(T, x1, x2, ...)
    literals::Vector{Float64}
end

lambda(body, vars) = eval(Expr(:->, Expr(:tuple, :__T, vars...), body))

function parse_formula(text::AbstractString, vars::Vector{Symbol}; kind=:num)
    length(text) <= 4000 || throw(Rejected("longer than 4000 characters"))
    tree = try Meta.parse(text) catch; throw(Rejected("does not parse")) end
    conditions, literals = Expr[], Float64[]
    body = rebuild(tree, vars, kind, conditions, literals)
    Formula(lambda(body, vars), [lambda(c, vars) for c in conditions], unique(literals))
end

run64(f, p) = Base.invokelatest(f, Float64, p...)

# High-precision value. Start above the exponent range of Float64 and double until two results agree.
# Returns nothing when the result does not settle. An exact zero is the usual false agreement, as in
# (1 + x^10) - 1, so zero is accepted only at 19,200 bits or more.
agree(a, b) = (isnan(a) && isnan(b)) || a == b || (isfinite(b) && abs(a - b) <= ldexp(abs(b), -100))
function exact(f, p; start=2400, cap=38400, zero_bits=19200)
    previous, bits = nothing, start
    while bits <= cap
        v = setprecision(BigFloat, bits) do
            Base.invokelatest(f, BigFloat, map(BigFloat, p)...)
        end
        previous !== nothing && agree(previous, v) && (!iszero(v) || bits >= zero_bits) && return v
        previous, bits = v, 2bits
    end
    nothing
end

# Float64 values as consecutive integers, so that a difference counts the values in between.
ordinal(x::Float64) = (i = reinterpret(Int64, x); i < 0 ? typemin(Int64) - i : i)
fromordinal(i::Int64) = reinterpret(Float64, i < 0 ? typemin(Int64) - i : i)
ulps(a, b) = abs(Int128(ordinal(a)) - Int128(ordinal(b)))
# Error in bits as in arXiv 2604.04854: log2 of the number of Float64 values in between, at most 53.
errorbits(got, want) = isnan(got) ? 53.0 : min(53.0, log2(1 + Float64(ulps(got, want))))

struct Domain
    vars::Vector{Symbol}
    pre::Function
    lo::Vector{Float64}
    hi::Vector{Float64}
end

# Simple bounds (variable against constant) narrow the sampling; the full precondition filters.
function domain(vars, pretext)
    n = length(vars)
    lo, hi = fill(-floatmax(), n), fill(floatmax(), n)
    pre = isempty(pretext) ? (T, x...) -> true : parse_formula(pretext, vars; kind=:bool).f
    constant(e) = try Float64(run64(parse_formula(string(e), Symbol[]).f, ())) catch; nothing end
    function walk(e)
        e isa Expr || return
        if e.head == :&&
            foreach(walk, e.args)
        elseif e.head == :comparison
            for i in 1:2:length(e.args)-2
                walk(Expr(:call, e.args[i+1], e.args[i], e.args[i+2]))
            end
        elseif e.head == :call && e.args[1] in (:<, :(<=), :>, :>=)
            op, a, b = e.args
            less = op in (:<, :(<=))
            for (v, other, upper) in ((a, b, less), (b, a, !less))
                i = findfirst(==(v), vars)
                c = constant(other)
                (i === nothing || c === nothing) && continue
                upper ? (hi[i] = min(hi[i], c)) : (lo[i] = max(lo[i], c))
            end
        end
    end
    isempty(pretext) || walk(Meta.parse(pretext))
    Domain(vars, pre, lo, hi)
end

inside(d::Domain, p) = all(d.lo .<= p .<= d.hi) && run64(d.pre, p)
# Uniform over bit patterns between the bounds.
draw(rng, lo, hi) = fromordinal(rand(rng, ordinal(lo):ordinal(hi)))
function random_point(rng, d::Domain)
    p = ntuple(i -> draw(rng, d.lo[i], d.hi[i]), length(d.vars))
    inside(d, p) ? p : nothing
end

struct Sample
    point::Tuple
    ref::Float64     # correctly rounded reference
    high::BigFloat   # high-precision reference
end

function sample(original::Formula, p)
    r = exact(original.f, p)
    (r === nothing || !isfinite(r)) ? nothing : Sample(p, Float64(r), r)
end

# The common inputs: at least n valid random points plus special values. Every arm is scored on these.
function inputs(original::Formula, d::Domain, seed; n=1000)
    rng = Xoshiro(seed)
    out = Sample[]
    for _ in 1:200n
        length(out) >= n && break
        p = random_point(rng, d)
        p === nothing && continue
        s = sample(original, p)
        s === nothing || push!(out, s)
    end
    random = length(out)
    specials = [0.0, -0.0, 1.0, -1.0, 2.0, -2.0, 0.5, -0.5, Float64(pi), -Float64(pi), nextfloat(0.0), -nextfloat(0.0),
                floatmin(), -floatmin(), floatmax(), -floatmax()]
    for i in eachindex(d.vars), v in [specials; d.lo[i]; d.hi[i]; nextfloat(d.lo[i]); prevfloat(d.hi[i])]
        base = random == 0 ? nothing : out[rand(rng, 1:random)].point
        for p in (ntuple(j -> v, length(d.vars)), base === nothing ? nothing : ntuple(j -> j == i ? v : base[j], length(d.vars)))
            (p === nothing || !inside(d, p)) && continue
            s = sample(original, p)
            s === nothing || push!(out, s)
        end
    end
    unique(s -> s.point, out) # a special value counts once
end

# Extra points next to every branch limit and every constant of a rewrite. Used for "means the same" only.
function branch_points(g::Formula, d::Domain, common, seed)
    rng = Xoshiro(seed + 1)
    points = Set{Tuple}()
    isempty(common) && return Tuple[]
    pick() = common[rand(rng, 1:length(common))].point
    near(p) = for i in eachindex(p), k in (0, 1, -1, 2, -2, 4, -4)
        o = clamp(Int128(ordinal(p[i])) + k, ordinal(-floatmax()), ordinal(floatmax()))
        q = ntuple(j -> j == i ? fromordinal(Int64(o)) : p[j], length(p))
        inside(d, q) && push!(points, q)
    end
    for c in g.literals, v in (c, -c), i in eachindex(d.vars)
        base = pick()
        near(ntuple(j -> j == i ? v : base[j], length(d.vars)))
    end
    for c in g.conditions
        found = 0
        for _ in 1:2000
            found >= 8 && break
            a, b = pick(), pick()
            at_a = run64(c, a)
            run64(c, b) == at_a && continue
            found += 1
            while any(ulps.(a, b) .> 1)
                m = ntuple(i -> fromordinal(Int64((Int128(ordinal(a[i])) + ordinal(b[i])) >> 1)), length(a))
                run64(c, m) == at_a ? (a = m) : (b = m)
            end
            near(a)
            near(b)
        end
    end
    collect(points)
end

# Compare a rewrite with the original on one set of common samples.
function judge(original::Formula, d::Domain, text::AbstractString, common, seed)
    g = try
        parse_formula(text, d.vars)
    catch e
        e isa Rejected || rethrow()
        return (; rejected=e.why, improved=false, same=false, strict=false, ok=false, before=NaN, after=NaN, checked=0, worst=[])
    end
    before = sum(errorbits(run64(original.f, s.point), s.ref) for s in common) / length(common)
    errors = [errorbits(run64(g.f, s.point), s.ref) for s in common]
    after = sum(errors) / length(common)
    extra = filter(!isnothing, [sample(original, p) for p in branch_points(g, d, common, seed)])
    same, strict, wrong = true, true, []
    for s in Iterators.flatten((common, extra))
        h = exact(g.f, s.point)
        close = h !== nothing && isfinite(h) && ulps(Float64(h), s.ref) <= 4
        strict &= h !== nothing && isfinite(h) && abs(h - s.high) <= ldexp(abs(s.high), -100)
        if !close
            same = false
            length(wrong) < 3 && all(w -> w[1] !== s.point, wrong) && push!(wrong, (s.point, s.ref, h === nothing ? NaN : Float64(h), :math))
        end
    end
    worst = wrong
    for i in sortperm(errors, rev=true)
        length(worst) >= 3 && break
        errors[i] >= 1 && all(w -> w[1] !== common[i].point, worst) && push!(worst, (common[i].point, common[i].ref, run64(g.f, common[i].point), :float))
    end
    improved = before - after >= 1
    (; rejected="", improved, same, strict=same && strict, ok=improved && same, before, after,
       checked=length(common) + length(extra), worst)
end
