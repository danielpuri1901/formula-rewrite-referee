using TOML
include(joinpath(@__DIR__, "referee.jl"))
include(joinpath(@__DIR__, "fpcore.jl"))
const ROOT = dirname(@__DIR__)
const SELECTION_SEED = 1
const FEEDBACK_SEED = 2
const ORDER_SEED = 20261228

formulas() = TOML.parsefile(joinpath(ROOT, "formulas.toml"))["formula"]

function load(entry)
    vars = Symbol.(entry["vars"])
    parse_formula(entry["body"], vars), domain(vars, entry["pre"])
end

# An answers file has one line per formula: "F07: expression".
function answers(path)
    out = Dict{String,String}()
    for line in eachline(path)
        m = match(r"^(F\d+):(.*)$", line)
        m === nothing || (out[m[1]] = strip(m[2]))
    end
    out
end

finite(x) = isnan(x) ? -1.0 : round(x, digits=3)
record(v) = Dict{String,Any}("rejected" => v.rejected, "improved" => v.improved, "same" => v.same, "strict" => v.strict,
    "ok" => v.ok, "error_before" => finite(v.before), "error_after" => finite(v.after), "inputs_checked" => v.checked)
