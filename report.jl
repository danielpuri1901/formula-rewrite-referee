# Count the results: julia report.jl -> results/summary.toml, results/table.md, results/chart.svg
include(joinpath(@__DIR__, "src", "common.jl"))

const ARMS = ["one try" => ["try1"], "loop" => ["try1", "loop2", "loop3"],
              "blind retry" => ["try1", "blind2", "blind3"], "Herbie" => ["herbie"]]

function summarize()
    result(name) = TOML.parsefile(joinpath(ROOT, "results", "$name.toml"))
    feedback, fresh = result("feedback"), result("fresh")
    ids = [e["id"] for e in formulas()]
    passed_feedback(id, t) = haskey(feedback[id], t) && feedback[id][t]["ok"]
    # An arm with more than one try answers with the first try that passed on the feedback inputs, else the original.
    function choice(id, tries)
        length(tries) == 1 && return only(tries)
        k = findfirst(t -> passed_feedback(id, t), tries)
        k === nothing ? nothing : tries[k]
    end
    verdict(id, tries, key) = (t = choice(id, tries); t !== nothing && haskey(fresh[id], t) && fresh[id][t][key])
    arms = map(ARMS) do (arm, tries)
        ok = [id for id in ids if verdict(id, tries, "ok")]
        rejected = Dict{String,Int}()
        for id in ids, (k, t) in enumerate(tries)
            any(u -> passed_feedback(id, u), tries[1:k-1]) && continue # not asked again
            why = haskey(fresh[id], t) ? fresh[id][t]["rejected"] : "no answer"
            isempty(why) || (rejected[why] = get(rejected, why, 0) + 1)
        end
        Dict{String,Any}("name" => arm, "ok" => length(ok), "fixed" => ok,
            "strict" => count(id -> verdict(id, tries, "strict"), ok),
            "passed_feedback_failed_fresh" => count(ids) do id
                t = choice(id, tries)
                t !== nothing && passed_feedback(id, t) && !verdict(id, tries, "ok")
            end,
            "more_accurate_but_meaning_changed" => count(id -> verdict(id, tries, "improved") && !verdict(id, tries, "same"), ids),
            "rejected_answers" => rejected)
    end
    loop, blind = Set(arms[2]["fixed"]), Set(arms[3]["fixed"])
    summary = Dict{String,Any}("formulas" => length(ids), "seed" => fresh["meta"]["seed"], "commit" => fresh["meta"]["commit"],
        "julia" => fresh["meta"]["julia"], "arm" => arms,
        "loop_against_blind_retry" => Dict("only_loop" => length(setdiff(loop, blind)), "only_blind_retry" => length(setdiff(blind, loop)),
            "both" => length(intersect(loop, blind)), "neither" => length(ids) - length(union(loop, blind))))
    status = joinpath(ROOT, "results", "herbie-status.toml")
    if isfile(status)
        counts = Dict{String,Int}()
        foreach(s -> counts[s] = get(counts, s, 0) + 1, values(TOML.parsefile(status)))
        summary["herbie_status"] = counts
    end
    open(io -> TOML.print(io, summary; sorted=true), joinpath(ROOT, "results", "summary.toml"), "w")
end

# The table and the chart read only the summary file and the formula names.
function draw()
    s = TOML.parsefile(joinpath(ROOT, "results", "summary.toml"))
    n, arms = s["formulas"], s["arm"]
    open(joinpath(ROOT, "results", "table.md"), "w") do io
        println(io, "| Arm | More accurate and same meaning | Also equal to 2^-100 | More accurate, meaning changed | Passed feedback inputs, failed fresh |\n|---|---|---|---|---|")
        for a in arms
            println(io, "| $(a["name"]) | $(a["ok"]) of $n | $(a["strict"]) of $n | $(a["more_accurate_but_meaning_changed"]) | $(a["passed_feedback_failed_fresh"]) |")
        end
        p = s["loop_against_blind_retry"]
        println(io, "\n| Loop against blind retry | Formulas |\n|---|---|\n| Only the loop fixed it | $(p["only_loop"]) |\n| Only blind retry fixed it | $(p["only_blind_retry"]) |\n| Both | $(p["both"]) |\n| Neither | $(p["neither"]) |")
        println(io, "\n| Formula | " * join([a["name"] for a in arms], " | ") * " |\n|---" * "|---"^length(arms) * "|")
        for e in formulas()
            println(io, "| $(e["id"]) $(e["name"]) | " * join([e["id"] in a["fixed"] ? "fixed" : "-" for a in arms], " | ") * " |")
        end
    end
    open(joinpath(ROOT, "results", "chart.svg"), "w") do io
        println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="640" height="$(60 + 40length(arms))" font-family="sans-serif" font-size="14">""")
        println(io, """<rect width="100%" height="100%" fill="white"/><text x="20" y="28" font-weight="bold">Formulas more accurate with the same meaning, out of $n</text>""")
        for (i, a) in enumerate(arms)
            y, w = 10 + 40i, 440 * a["ok"] / n
            println(io, """<text x="20" y="$(y + 17)">$(a["name"])</text><rect x="120" y="$y" width="$w" height="24" fill="#222"/><text x="$(128 + w)" y="$(y + 17)">$(a["ok"])</text>""")
        end
        println(io, "</svg>")
    end
    print(read(joinpath(ROOT, "results", "table.md"), String))
end

summarize()
draw()
