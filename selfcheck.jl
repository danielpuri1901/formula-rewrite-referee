# Planted mistakes that the referee must catch, and good rewrites that it must pass.
using Test
include(joinpath(@__DIR__, "src", "common.jl"))

function check(body, pre, rewrite; vars=[:x])
    f, d = parse_formula(body, vars), domain(vars, pre)
    judge(f, d, rewrite, inputs(f, d, 7), 7)
end

const BODY, PRE = "sqrt(x + 1) - sqrt(x)", "(0 <= x <= 1e300)"
const GOOD = "1 / (sqrt(x + 1) + sqrt(x))"

@testset "referee" begin
    @testset "good rewrite passes" begin
        v = check(BODY, PRE, GOOD)
        @test v.ok
        @test v.strict
        @test v.before - v.after > 1
        @test v.checked >= 1000
    end
    @testset "the original is the same but not better" begin
        v = check(BODY, PRE, BODY)
        @test v.same && !v.improved && !v.ok
    end
    @testset "dropped term" begin
        @test !check(BODY, PRE, "1 / (2 * sqrt(x))").same
    end
    @testset "changed constant" begin
        @test !check(BODY, PRE, "1 / (sqrt(x + 1.001) + sqrt(x))").same
    end
    @testset "smaller domain" begin
        @test !check(BODY, PRE, "1 / (sqrt(x + 1) + x / sqrt(x))").same   # undefined at 0
    end
    @testset "forbidden function and syntax" begin
        for bad in ["run(`ls`)", "big(x)", "Base.sqrt(x)", "eval(x)", "@time x", "x; x", "y + 1", "x = 1", "(x > 0) + 1",
                    "sqrt(x) end", "[x][1]", "1f0 + x", "true"]
            v = check(BODY, PRE, bad)
            @test !isempty(v.rejected) && !v.ok
        end
    end
    @testset "wrong branch limit" begin
        # The series 0.5/sqrt(x) is within 4 ULP only for large x.
        @test check(BODY, PRE, "x < 1e16 ? $GOOD : 0.5 / sqrt(x)").ok
        @test !check(BODY, PRE, "x < 1e6 ? $GOOD : 0.5 / sqrt(x)").same
        @test !check(BODY, PRE, "(x > 1.5 && x < 1.5000000000001) ? 0.0 : $GOOD").same
    end
    @testset "trap: (1 + x) - 1 at tiny x" begin
        f = parse_formula("(1 + x) - 1", [:x])
        @test exact(f.f, (1e-300,); start=128, zero_bits=0) == 0 # the trap: 128 and 256 bits agree on 0
        @test Float64(exact(f.f, (1e-300,))) == 1e-300      # the referee starts high enough
        v = check("(1 + x) - 1", "(0 < x < 1)", "x")
        @test v.ok && v.strict
    end
    @testset "trap at a higher power: two high precisions agree on 0" begin
        f = parse_formula("(1 + x^10) - 1", [:x])
        @test exact(f.f, (1e-300,); zero_bits=0) == 0
        @test exact(f.f, (1e-300,)) > 0
    end
    @testset "literals mean the written Float64 in both arithmetics" begin
        f = parse_formula("x - 0.1", [:x])
        @test exact(f.f, (0.1,)) == 0 && run64(f.f, (0.1,)) == 0
    end
    @testset "error in bits" begin
        @test errorbits(1.0, 1.0) == 0 && errorbits(-0.0, 0.0) == 0
        @test errorbits(nextfloat(1.0), 1.0) == 1
        @test errorbits(NaN, 1.0) == 53 && errorbits(-1.0, 1.0) == 53
    end
    @testset "FPCore reader" begin
        c = read_core(sexps("(FPCore (x) :pre (<= 0 x 1) ; note\n (let* ((a (+ x 1)) (b (* a a))) (if (< x 0.5) (fabs b) (- b))))")[1])
        g = parse_formula(c.body, [:x])
        @test run64(g.f, (0.25,)) == 1.5625 && run64(g.f, (1.0,)) == -4.0
        @test domain([:x], c.pre).hi == [1.0]
    end
end
