# julia judge.jl feedback            judge every answers file on the feedback inputs -> results/feedback.toml
# julia judge.jl fresh <commit sha>  final judgement on inputs seeded by that commit -> results/fresh.toml
include(joinpath(@__DIR__, "src", "common.jl"))

show_point(e, p) = join(["$v = $x" for (v, x) in zip(e["vars"], p)], ", ")

function message(e, v)
    isempty(v.rejected) || return "The referee rejected your answer: $(v.rejected)."
    lines = ["Verdict: " * (v.same ? "same mathematical value on all tested inputs" : "NOT the same mathematical value as the original (or undefined where the original is defined)") *
             "; " * (v.improved ? "more accurate" : "NOT more accurate (needs at least 1 bit less mean error)") * ".",
             "Mean error in bits: original $(finite(v.before)), your answer $(finite(v.after))."]
    for (p, want, got, kind) in v.worst
        what = kind == :math ? "in exact arithmetic your answer gives" : "in Float64 your answer gives"
        push!(lines, "At $(show_point(e, p)): the correct value is $want, $what $got.")
    end
    join(lines, "\n")
end

files() = filter(endswith(".txt"), readdir(joinpath(ROOT, "answers")))

function main(mode, sha="")
    seed = mode == "fresh" ? parse(UInt64, sha[1:15], base=16) : UInt64(FEEDBACK_SEED)
    all_answers = Dict(splitext(f)[1] => answers(joinpath(ROOT, "answers", f)) for f in files())
    out = Dict{String,Any}()
    for e in formulas()
        f, d = load(e)
        common = inputs(f, d, seed)
        row = Dict{String,Any}()
        for (name, a) in all_answers
            haskey(a, e["id"]) || continue
            v = judge(f, d, a[e["id"]], common, seed)
            row[name] = record(v)
            mode == "fresh" || (row[name]["message"] = message(e, v))
        end
        println(e["id"], " ", join(["$k=$(v["ok"])" for (k, v) in row], " "))
        row["common_inputs"] = length(common)
        out[e["id"]] = row
    end
    out["meta"] = Dict("seed" => string(seed), "mode" => mode, "julia" => string(VERSION), "commit" => sha)
    mkpath(joinpath(ROOT, "results"))
    open(io -> TOML.print(io, out; sorted=true), joinpath(ROOT, "results", "$mode.toml"), "w")
end

main(ARGS...)
