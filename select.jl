# Choose the 30 formulas from FPBench by rule. Writes formulas.toml and results/selection.toml.
include(joinpath(@__DIR__, "src", "common.jl"))

function main(; limit=5.0, wanted=30)
    dir = joinpath(ROOT, "third_party", "FPBench")
    seen, pool, skipped = Set(), [], Dict{String,Int}()
    for file in sort(filter(endswith(".fpcore"), readdir(dir))), core in sexps(read(joinpath(dir, file), String))
        try
            c = read_core(core)
            (c.body, c.pre) in seen && continue
            push!(seen, (c.body, c.pre))
            vars = Symbol.(c.vars)
            f, d = parse_formula(c.body, vars), domain(vars, c.pre)
            common = inputs(f, d, SELECTION_SEED)
            length(common) >= 1000 || throw(Unsupported("fewer than 1000 valid inputs"))
            mean = sum(errorbits(run64(f.f, s.point), s.ref) for s in common) / length(common)
            push!(pool, (; c..., file, mean))
            println(rpad(file, 28), rpad(c.name, 40), round(mean, digits=2))
        catch e
            e isa Union{Unsupported,Rejected} || rethrow()
            skipped[e.why] = get(skipped, e.why, 0) + 1
        end
    end
    qualifying = filter(c -> c.mean >= limit, pool)
    lowered = length(qualifying) < wanted
    if lowered
        limit = 2.0
        qualifying = filter(c -> c.mean >= limit, pool)
    end
    chosen = shuffle(Xoshiro(ORDER_SEED), qualifying)[1:min(wanted, end)]
    entries = [Dict("id" => "F" * lpad(i, 2, '0'), "name" => c.name, "file" => c.file, "vars" => c.vars, "pre" => c.pre,
                    "body" => c.body, "fpcore" => c.fpcore, "error_on_selection_inputs" => finite(c.mean))
               for (i, c) in enumerate(chosen)]
    mkpath(joinpath(ROOT, "results"))
    open(io -> TOML.print(io, Dict("formula" => entries)), joinpath(ROOT, "formulas.toml"), "w")
    open(joinpath(ROOT, "results", "selection.toml"), "w") do io
        TOML.print(io, Dict("julia" => string(VERSION), "limit_bits" => limit, "limit_was_lowered" => lowered,
            "usable" => length(pool), "qualifying" => length(qualifying), "chosen" => length(chosen),
            "order_seed" => ORDER_SEED, "selection_input_seed" => SELECTION_SEED, "skipped" => skipped))
    end
    println("usable $(length(pool)), qualifying $(length(qualifying)) at $limit bits, chosen $(length(chosen))")
end

main()
