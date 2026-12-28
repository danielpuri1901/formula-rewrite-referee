# Count the results of all runs: julia report.jl -> results/summary.toml, results/table.md, results/chart.svg
include(joinpath(@__DIR__, "src", "common.jl"))

const ARMS = ["one try" => ["try1"], "loop" => ["try1", "loop2", "loop3"], "blind retry" => ["try1", "blind2", "blind3"]]
const MODELS = ["haiku", "opus"]

fresh_path(run) = joinpath(ROOT, "results", "fresh", "$run.toml")

# One arm of one run. An arm with more than one try answers with the first try that passed on the
# feedback inputs, else with the original.
function score(run, tries, ids)
    feedback = TOML.parsefile(joinpath(ROOT, "runs", run, "feedback.toml"))
    fresh = TOML.parsefile(fresh_path(run))
    passed_feedback(id, t) = haskey(feedback[id], t) && feedback[id][t]["ok"]
    function choice(id)
        length(tries) == 1 && return only(tries)
        k = findfirst(t -> passed_feedback(id, t), tries)
        k === nothing ? nothing : tries[k]
    end
    verdict(id) = (t = choice(id); t !== nothing && haskey(fresh[id], t) ? fresh[id][t] : nothing)
    is(id, key) = (v = verdict(id); v !== nothing && v[key])
    before(id) = fresh[id]["error_original"]
    after(v) = v !== nothing && v["error_after"] >= 0
    rejected = Dict{String,Int}()
    for id in ids, (k, t) in enumerate(tries)
        any(u -> passed_feedback(id, u), tries[1:k-1]) && continue # not asked again
        why = haskey(fresh[id], t) ? fresh[id][t]["rejected"] : "no answer"
        isempty(why) || (rejected[why] = get(rejected, why, 0) + 1)
    end
    fixed = [id for id in ids if is(id, "ok")]
    Dict{String,Any}("ok" => length(fixed), "fixed" => fixed,
        "strict" => count(id -> is(id, "strict"), fixed),
        "meaning_changed" => count(id -> is(id, "improved") && !is(id, "same"), ids),
        "passed_feedback_failed_fresh" => count(ids) do id
            t = choice(id)
            t !== nothing && passed_feedback(id, t) && !is(id, "ok")
        end,
        "mean_error_original" => finite(sum(before, ids) / length(ids)),
        "mean_error_after" => finite(sum(id -> is(id, "ok") ? verdict(id)["error_after"] : before(id), ids) / length(ids)),
        "mean_error_as_given" => finite(sum(id -> after(verdict(id)) ? verdict(id)["error_after"] : before(id), ids) / length(ids)),
        "rejected_answers" => rejected)
end

function summarize()
    ids = [e["id"] for e in formulas()]
    runs = [r for r in ["$m-$n" for m in MODELS for n in 1:3] if isfile(fresh_path(r))]
    metas = [TOML.parsefile(fresh_path(r))["meta"] for r in [runs; "herbie"] if isfile(fresh_path(r))]
    allequal((m["seed"], m["julia"]) for m in metas) || error("the runs were judged with different seeds or Julia versions")
    out = Dict{String,Any}("formulas" => length(ids), "seed" => metas[1]["seed"], "commit" => metas[1]["commit"],
                           "julia" => metas[1]["julia"], "run" => [], "model" => Dict{String,Any}())
    for run in runs
        r = Dict{String,Any}("name" => run, "one_try" => score(run, ARMS[1][2], ids),
                             "loop" => score(run, ARMS[2][2], ids), "blind_retry" => score(run, ARMS[3][2], ids))
        loop, blind = Set(r["loop"]["fixed"]), Set(r["blind_retry"]["fixed"])
        r["only_loop"], r["only_blind_retry"] = length(setdiff(loop, blind)), length(setdiff(blind, loop))
        r["both"], r["neither"] = length(intersect(loop, blind)), length(ids) - length(union(loop, blind))
        r["loop_beats_one_try"] = length(loop) > r["one_try"]["ok"]
        r["loop_beats_blind_retry"] = length(loop) > length(blind)
        push!(out["run"], r)
    end
    for m in MODELS
        mine = [r for r in out["run"] if startswith(r["name"], m)]
        won = count(r -> r["loop_beats_blind_retry"], mine)
        isempty(mine) || (out["model"][m] = Dict("runs" => length(mine), "loop_beats_blind_retry" => won, "loop_useful" => won >= 2))
    end
    isfile(fresh_path("herbie")) && (out["herbie"] = score("herbie", ["herbie"], ids))
    gap = joinpath(ROOT, "results", "herbie-gap.toml")
    isfile(gap) && (out["herbie_gap"] = TOML.parsefile(gap))
    open(io -> TOML.print(io, out; sorted=true), joinpath(ROOT, "results", "summary.toml"), "w")
end

# The table and the chart read only the summary file and the formula names.
function draw()
    s = TOML.parsefile(joinpath(ROOT, "results", "summary.toml"))
    n, runs, herbie = s["formulas"], s["run"], get(s, "herbie", nothing)
    keys_ = ["one_try", "loop", "blind_retry"]
    row(cells) = "| " * join(cells, " | ") * " |"
    header(cells) = row(cells) * "\n" * "|---" ^ length(cells) * "|"
    open(joinpath(ROOT, "results", "table.md"), "w") do io
        println(io, "Formulas that became more accurate and still mean the same, of $n:\n")
        println(io, header(["Run", "One try", "Loop", "Blind retry", "Only loop", "Only blind retry"]))
        for r in runs
            println(io, row([r["name"]; [r[k]["ok"] for k in keys_]; r["only_loop"]; r["only_blind_retry"]]))
        end
        herbie === nothing || println(io, row(["Herbie", herbie["ok"], "", "", "", ""]))
        for (title, key) in [("Also equal to 2^-100", "strict"), ("More accurate, meaning changed", "meaning_changed"),
                             ("Passed the feedback inputs, failed the fresh ones", "passed_feedback_failed_fresh")]
            println(io, "\n$title:\n\n", header(["Run", "One try", "Loop", "Blind retry"]))
            foreach(r -> println(io, row([r["name"]; [r[k][key] for k in keys_]])), runs)
            herbie === nothing || println(io, row(["Herbie", herbie[key], "", ""]))
        end
        original = runs[1]["one_try"]["mean_error_original"]
        println(io, "\nMean error in bits over the $n formulas. The originals have $original. First number: a rewrite that does not pass counts as the original. Second number: every answer as given.\n")
        println(io, header(["Run", "One try", "Loop", "Blind retry"]))
        both(a) = "$(a["mean_error_after"]) / $(a["mean_error_as_given"])"
        foreach(r -> println(io, row([r["name"]; [both(r[k]) for k in keys_]])), runs)
        herbie === nothing || println(io, row(["Herbie", both(herbie), "", ""]))
        groups = [(m, filter(r -> startswith(r["name"], m), runs)) for m in MODELS]
        filter!(g -> !isempty(g[2]), groups)
        println(io, "\nRuns that fixed each formula:\n")
        println(io, header(["Formula"; ["$m $(replace(k, "_" => " "))" for (m, _) in groups for k in keys_]; "Herbie"]))
        for e in formulas()
            cells = ["$(count(r -> e["id"] in r[k]["fixed"], g))" for (_, g) in groups for k in keys_]
            h = herbie === nothing ? "" : e["id"] in herbie["fixed"] ? "1" : "0"
            println(io, row(["$(e["id"]) $(e["name"])"; cells; h]))
        end
        if haskey(s, "herbie_gap")
            println(io, "\nAdded after the first result, not part of the number. Where Herbie was more accurate but changed the meaning, the largest gap to the reference (the limit is 4 ULP):\n")
            println(io, header(["Formula", "Largest gap in ULP", "Inputs with no value", "Input with the largest gap"]))
            for (id, g) in sort(collect(s["herbie_gap"]); by=first)
                gap = g["largest_gap_ulp"]
                println(io, row([id, gap < 1e6 ? string(round(Int, gap)) : string(round(gap, sigdigits=2)), g["points_without_value"], g["at"]]))
            end
        end
    end
    bars = [("$m $(replace(k, "_" => " "))", [r[k]["ok"] for r in runs if startswith(r["name"], m)]) for m in MODELS for k in keys_]
    filter!(b -> !isempty(b[2]), bars)
    herbie === nothing || push!(bars, ("Herbie", [herbie["ok"]]))
    open(joinpath(ROOT, "results", "chart.svg"), "w") do io
        println(io, """<svg xmlns="http://www.w3.org/2000/svg" width="680" height="$(60 + 34length(bars))" font-family="sans-serif" font-size="14">""")
        println(io, """<rect width="100%" height="100%" fill="white"/><text x="20" y="28" font-weight="bold">Formulas fixed out of $n: mean of the runs, then each run</text>""")
        for (i, (name, values)) in enumerate(bars)
            y, w = 10 + 34i, 400 * sum(values) / length(values) / n
            println(io, """<text x="20" y="$(y + 16)">$name</text><rect x="170" y="$y" width="$w" height="22" fill="#222"/><text x="$(178 + w)" y="$(y + 16)">$(join(values, ", "))</text>""")
        end
        println(io, "</svg>")
    end
    print(read(joinpath(ROOT, "results", "table.md"), String))
end

summarize()
draw()
