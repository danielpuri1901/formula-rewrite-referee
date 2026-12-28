# Build the tables from the result files: julia report.jl
include(joinpath(@__DIR__, "src", "common.jl"))

const ARMS = ["one try" => ["try1"], "loop" => ["try1", "loop2", "loop3"],
              "blind retry" => ["try1", "blind2", "blind3"], "Herbie" => ["herbie"]]

function main()
    result(name) = TOML.parsefile(joinpath(ROOT, "results", "$name.toml"))
    feedback, fresh = result("feedback"), result("fresh")
    ids = [e["id"] for e in formulas()]
    # An arm with more than one try answers with the first try that passed on the feedback inputs, else the original.
    function choice(id, tries)
        length(tries) == 1 && return only(tries)
        k = findfirst(t -> haskey(feedback[id], t) && feedback[id][t]["ok"], tries)
        k === nothing ? nothing : tries[k]
    end
    verdict(id, tries, key) = (t = choice(id, tries); t !== nothing && haskey(fresh[id], t) && fresh[id][t][key])
    println("| Arm | More accurate and same meaning | Also equal to 2^-100 |\n|---|---|---|")
    for (arm, tries) in ARMS
        ok = count(id -> verdict(id, tries, "ok"), ids)
        strict = count(id -> verdict(id, tries, "ok") && verdict(id, tries, "strict"), ids)
        println("| $arm | $ok of $(length(ids)) | $strict of $(length(ids)) |")
    end
    println("\n| Formula | " * join(first.(ARMS), " | ") * " |\n|---" ^ 1 * "|---" ^ length(ARMS) * "|")
    for e in formulas()
        marks = [verdict(e["id"], tries, "ok") ? "fixed" : "-" for (_, tries) in ARMS]
        println("| $(e["id"]) $(e["name"]) | " * join(marks, " | ") * " |")
    end
end

main()
