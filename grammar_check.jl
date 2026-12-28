# Added after the results. Would the rejected answers pass if the referee could compare two conditions?
# The referee stays as it is. This script rewrites `A == B` and `A != B`, where A and B are conditions, into && and ||,
# and removes the backslash from `\|`. Then the same referee judges the answer on the same fresh inputs.
# julia grammar_check.jl -> results/grammar-check.toml
include(joinpath(@__DIR__, "src", "common.jl"))

isbool(e) = e isa Expr && (e.head in (:&&, :||, :comparison) || (e.head == :call && (e.args[1] == :! || haskey(COMPARE, e.args[1])))) ||
            (e isa Expr && e.head == :block && isbool(last(e.args)))
negate(e) = Expr(:call, :!, e)
both(a, b) = Expr(:&&, a, b)
either(a, b) = Expr(:||, a, b)
function spell_out(e)
    e isa Expr || return e
    e = Expr(e.head, map(spell_out, filter(a -> !(a isa LineNumberNode), e.args))...)
    if e.head == :call && e.args[1] in (:(==), :!=) && all(isbool, e.args[2:3])
        op, a, b = e.args
        return op == :(==) ? either(both(a, b), both(negate(a), negate(b))) : either(both(a, negate(b)), both(negate(a), b))
    end
    e
end

function main()
    seed = parse(UInt64, TOML.parsefile(joinpath(ROOT, "results", "fresh", "opus-1.toml"))["meta"]["seed"])
    known = Dict(e["id"] => e for e in formulas())
    out = Dict{String,Any}()
    for run in ["opus-1", "opus-2", "opus-3", "haiku-1", "haiku-2", "haiku-3"]
        fresh = TOML.parsefile(joinpath(ROOT, "results", "fresh", "$run.toml"))
        for id in sort(collect(keys(known))), (try_, v) in fresh[id]
            v isa Dict && !isempty(v["rejected"]) || continue
            text = replace(answers(joinpath(ROOT, "runs", run, "answers", "$try_.txt"))[id], "\\|" => "|")
            f, d = load(known[id])
            tree = Meta.parse(text; raise=false)
            w = judge(f, d, string(spell_out(tree)), inputs(f, d, seed), seed)
            get!(out, run, Dict{String,Any}())["$id $try_"] = record(w)
            println("$run $id $try_: ok=$(w.ok) same=$(w.same) after=$(w.after) $(w.rejected)")
        end
    end
    open(io -> TOML.print(io, out; sorted=true), joinpath(ROOT, "results", "grammar-check.toml"), "w")
end

# The rewriting itself: every pair of conditions must keep its truth value.
for (a, b) in ((1, 1), (1, -1), (-1, 1), (-1, -1)), op in ("==", "!=")
    g = parse_formula(string(spell_out(Meta.parse("((a < 0) $op (b < 0)) ? 1 : 0"))), [:a, :b])
    @assert run64(g.f, (Float64(a), Float64(b))) == (op == "==" ? (a < 0) == (b < 0) : (a < 0) != (b < 0))
end
main()
