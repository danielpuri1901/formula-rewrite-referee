# Read FPCore (the S-expression format of FPBench and Herbie) and write one line of Julia.
struct Unsupported <: Exception
    why::String
end

function sexps(src)
    stack = [Any[]]
    for m in eachmatch(r"\"(?:\\.|[^\"])*\"|;[^\n]*|[()\[\]]|[^\s()\[\]\";]+", src)
        t = m.match
        startswith(t, ";") && continue
        if t in ("(", "[")
            push!(stack, Any[])
        elseif t in (")", "]")
            x = pop!(stack)
            push!(stack[end], x)
        else
            push!(stack[end], String(t))
        end
    end
    only(stack)
end

sexp_text(x) = x isa String ? x : "(" * join(map(sexp_text, x), " ") * ")"

const RENAMED = Dict("fabs" => "abs", "fmin" => "min", "fmax" => "max", "pow" => "^", "atan2" => "atan")
const NAMED = Dict("PI" => "pi", "E" => "ℯ", "LN2" => "log(2)", "LN10" => "log(10)", "LOG2E" => "log2(ℯ)",
    "LOG10E" => "log10(ℯ)", "PI_2" => "(pi/2)", "PI_4" => "(pi/4)", "M_1_PI" => "(1/pi)", "M_2_PI" => "(2/pi)",
    "M_2_SQRTPI" => "(2/sqrt(pi))", "SQRT2" => "sqrt(2)", "SQRT1_2" => "sqrt(1/2)", "INFINITY" => "Inf")
const RESERVED = Set(["pi", "Inf", "NaN", "if", "else", "end", "for", "while", "let", "function", "in", "isa", "true", "false",
    "const", "global", "local", "begin", "do", "try", "catch", "return", "break", "continue", "struct", "module", "using",
    "import", "export", "quote", "macro", "baremodule", "elseif", "finally"])

function julia_name(v::String)
    s = replace(v, r"[^A-Za-z0-9_]" => "_")
    occursin(r"^[A-Za-z]", s) || (s = "v" * s)
    s in RESERVED ? s * "_" : s
end

function to_julia(x, env::Dict{String,String})
    if x isa String
        haskey(env, x) && return env[x]
        haskey(NAMED, x) && return NAMED[x]
        occursin(r"^[+-]?\d+/\d+$", x) && return "($x)"
        occursin(r"^[+-]?(\d+(\.\d*)?|\.\d+)([eE][+-]?\d+)?$", x) && return startswith(x, "-") ? "($x)" : String(lstrip(x, '+'))
        throw(Unsupported("atom $x"))
    end
    isempty(x) && throw(Unsupported("empty list"))
    op = x[1]
    op isa String || throw(Unsupported("operator"))
    if op in ("let", "let*")
        inner = copy(env)
        for (name, value) in x[2]
            name isa String || throw(Unsupported("tensor binding"))
            inner[name] = "(" * to_julia(value, op == "let" ? env : inner) * ")"
        end
        return to_julia(x[3], inner)
    end
    args = [to_julia(a, env) for a in x[2:end]]
    if op == "if"
        return "($(args[1]) ? $(args[2]) : $(args[3]))"
    elseif op in ("and", "or")
        return "(" * join(args, op == "and" ? " && " : " || ") * ")"
    elseif op == "not"
        return "!($(args[1]))"
    elseif op in ("<", "<=", ">", ">=", "==")
        return "(" * join(args, " $op ") * ")"
    elseif op == "!="
        length(args) == 2 || throw(Unsupported("!= with more than 2 arguments"))
        return "($(args[1]) != $(args[2]))"
    elseif op == "-" && length(args) == 1
        return "(-($(args[1])))"
    elseif op in ("+", "-", "*", "/")
        return "(" * join(args, " $op ") * ")"
    elseif op == "pow"
        return "(($(args[1])) ^ ($(args[2])))"
    end
    name = get(RENAMED, op, op)
    haskey(OPS, Symbol(name)) || throw(Unsupported("operation $op"))
    "$name(" * join(args, ", ") * ")"
end

# One FPCore -> (name, vars, pre, body, fpcore text). Throws Unsupported.
function read_core(core)
    core[1] == "FPCore" || throw(Unsupported("not an FPCore"))
    i = core[2] isa String ? 3 : 2
    args = core[i]
    all(a -> a isa String, args) || throw(Unsupported("annotated or tensor argument"))
    props = Dict{String,Any}()
    rest = core[i+1:end]
    while length(rest) > 1
        props[rest[1]] = rest[2]
        rest = rest[3:end]
    end
    get(props, ":precision", "binary64") == "binary64" || throw(Unsupported("precision"))
    env = Dict{String,String}(a => julia_name(a) for a in args)
    vars = String[env[a] for a in args]
    allunique(vars) && !isempty(vars) || throw(Unsupported("variables"))
    pre = haskey(props, ":pre") ? to_julia(props[":pre"], env) : ""
    name = strip(get(props, ":name", "\"unnamed\""), '"')
    (; name=String(name), vars, pre, body=to_julia(only(rest), env), fpcore=sexp_text(core))
end
