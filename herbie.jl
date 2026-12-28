# julia herbie.jl write           formulas.toml -> results/herbie-in.fpcore
# julia herbie.jl read            results/herbie-out.fpcore -> runs/herbie/answers/herbie.txt
# julia herbie.jl smoke-write     two known formulas that are not among the arms' answers, to test the install
# julia herbie.jl smoke-check     Herbie's rewrites of those two must pass the referee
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
    mkpath(joinpath(ROOT, "runs", "herbie", "answers"))
    if mode == "smoke-write"
        write(joinpath(ROOT, "results", "smoke-in.fpcore"),
              "(FPCore (x) :name \"S1\" :pre (<= 0 x 1e300) (- (sqrt (+ x 1)) (sqrt x)))\n" *
              "(FPCore (x) :name \"S2\" :pre (< -1 x 1) (- (exp x) 1))\n")
    elseif mode == "smoke-check"
        originals = sexps(read(joinpath(ROOT, "results", "smoke-in.fpcore"), String))
        outputs = sexps(read(joinpath(ROOT, "results", "smoke-out.fpcore"), String))
        length(outputs) == 2 || error("expected 2 outputs, got $(length(outputs))")
        for (a, b) in zip(originals, outputs)
            o, r = read_core(a), read_core(b)
            vars = Symbol.(o.vars)
            f, d = parse_formula(o.body, vars), domain(vars, o.pre)
            v = judge(f, d, r.body, inputs(f, d, 7), 7)
            println(r.body, " => ok=$(v.ok) before=$(v.before) after=$(v.after) $(v.rejected)")
            v.ok || error("Herbie smoke rewrite did not pass")
        end
    elseif mode == "crashed"
        status = TOML.parsefile(joinpath(ROOT, "results", "herbie-status.toml"))
        write(joinpath(ROOT, "results", "herbie-crashed.fpcore"),
              join([renamed(e) for e in formulas() if status[e["id"]] != "output"], "\n") * "\n")
    elseif mode == "write"
        write(joinpath(ROOT, "results", "herbie-in.fpcore"), join(map(renamed, formulas()), "\n") * "\n")
    else
        text = read(joinpath(ROOT, "results", "herbie-out.fpcore"), String)
        status = Dict{String,String}(e["id"] => "no output" for e in formulas())
        open(joinpath(ROOT, "runs", "herbie", "answers", "herbie.txt"), "w") do io
            for core in sexps(text)
                k = findfirst(==(":name"), core)
                id = String(strip(core[k+1], '"'))
                try
                    println(io, "$id: ", read_core(core).body)
                    status[id] = "output"
                catch e
                    e isa Unsupported || rethrow()
                    status[id] = "unknown to our reader: $(e.why)"
                end
            end
        end
        # Herbie writes a comment line for a formula that crashed, failed or timed out.
        for line in eachline(IOBuffer(text))
            m = match(r"^;;.*?(Error|Crash|times out).*?(F\d+)", line)
            m === nothing || (status[m[2]] = m[1] == "times out" ? "timed out" : "Herbie " * lowercase(m[1]))
        end
        open(io -> TOML.print(io, status; sorted=true), joinpath(ROOT, "results", "herbie-status.toml"), "w")
        for (id, s) in sort(collect(status))
            s == "output" || println(id, ": ", s)
        end
        println(count(==("output"), values(status)), " of ", length(status), " formulas have Herbie output")
    end
end

main(ARGS...)
