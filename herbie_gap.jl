# Added after the first result, not part of the number:
# julia herbie_gap.jl <commit sha>  -> results/herbie-gap.toml
# For each formula where Herbie was more accurate but changed the meaning, the largest distance from the reference.
include(joinpath(@__DIR__, "src", "common.jl"))

function main(sha)
    seed = parse(UInt64, sha[1:15], base=16) # the seed and the inputs of the fresh judgement
    fresh = TOML.parsefile(joinpath(ROOT, "results", "fresh", "herbie.toml"))
    rewrites = answers(joinpath(ROOT, "runs", "herbie", "answers", "herbie.txt"))
    out = Dict{String,Any}()
    for e in formulas()
        v = fresh[e["id"]]["herbie"]
        v["improved"] && !v["same"] || continue
        f, d = load(e)
        common = inputs(f, d, seed)
        g = parse_formula(rewrites[e["id"]], d.vars)
        extra = filter(!isnothing, [sample(f, p) for p in branch_points(g, d, common, seed)])
        gap, undefined, at = 0.0, 0, ""
        for s in Iterators.flatten((common, extra))
            h = exact(g.f, s.point)
            if h === nothing || !isfinite(h)
                undefined += 1
            elseif ulps(Float64(h), s.ref) > gap
                gap = Float64(ulps(Float64(h), s.ref))
                at = join(["$x = $y" for (x, y) in zip(e["vars"], s.point)], ", ")
            end
        end
        out[e["id"]] = Dict("largest_gap_ulp" => gap, "points_without_value" => undefined, "at" => at)
        println(e["id"], " largest gap ", gap, " ULP, no value at ", undefined, " points")
    end
    open(io -> TOML.print(io, out; sorted=true), joinpath(ROOT, "results", "herbie-gap.toml"), "w")
end

main(ARGS...)
