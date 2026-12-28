# julia herbie.jl write           formulas.toml -> results/herbie-in.fpcore
# julia herbie.jl read            results/herbie-out.fpcore -> answers/herbie.txt
include(joinpath(@__DIR__, "src", "common.jl"))

# Set :name to the formula id, so that the output can be matched.
function renamed(e)
    core = only(sexps(e["fpcore"]))
    i = core[2] isa String ? 3 : 2
    head, rest = core[1:i], core[i+1:end]
    k = findfirst(==(":name"), rest)
    k === nothing || deleteat!(rest, k:k+1)
    sexp_text([head; ":name"; "\"$(e["id"])\""; rest])
end

function main(mode)
    mkpath(joinpath(ROOT, "results"))
    mkpath(joinpath(ROOT, "answers"))
    if mode == "write"
        write(joinpath(ROOT, "results", "herbie-in.fpcore"), join(map(renamed, formulas()), "\n") * "\n")
    else
        open(joinpath(ROOT, "answers", "herbie.txt"), "w") do io
            for core in sexps(read(joinpath(ROOT, "results", "herbie-out.fpcore"), String))
                k = findfirst(==(":name"), core)
                id = strip(core[k+1], '"')
                body = try read_core(core).body catch e; e isa Unsupported || rethrow(); "unsupported($(e.why))" end
                println(io, "$id: $body")
            end
        end
    end
end

main(ARGS...)
