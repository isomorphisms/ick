module emitted;

version (LeftE5M3Layout)
{
    import icky.imprecise : Float16;
    import icky.experimental.e5m3_left : E5M3 = LeftE5M3;
}
else
    import icky.imprecise;

nothrow @nogc:
extern(C) int putchar(int value);

// Stable disassembly roots. Keep the boundary even with -inline, but let
// the compiler optimize the actual operators and their callees normally.
extern(C) ushort grid_add(E5M3 left, E5M3 right)
{
    pragma(inline, false);
    return (left + right).code();
}

extern(C) ushort grid_subtract(E5M3 left, E5M3 right)
{
    pragma(inline, false);
    return (left - right).code();
}

extern(C) ushort grid_negate(E5M3 value)
{
    pragma(inline, false);
    return (-value).code();
}

extern(C) bool grid_equal(E5M3 left, E5M3 right)
{
    pragma(inline, false);
    return left.equal(right);
}

extern(C) bool grid_less(E5M3 left, E5M3 right)
{
    pragma(inline, false);
    return left.less(right);
}

// Legal widening in the same executable as the five restricted operations.
extern(C) ushort explicit_product(E5M3 left, E5M3 right)
{
    pragma(inline, false);
    version (LeftE5M3Layout)
        return (left.widen() * right.widen()).code();
    else
        return (Float16.from_float(left.to_float()) * Float16.from_float(right.to_float())).code();
}

extern(C) ushort explicit_quotient(E5M3 left, E5M3 right)
{
    pragma(inline, false);
    version (LeftE5M3Layout)
        return (left.widen() / right.widen()).code();
    else
        return (Float16.from_float(left.to_float()) / Float16.from_float(right.to_float())).code();
}

private void word(uint value)
{
    assert(value < 512);
    int low = putchar(cast(int)(value & 255));
    int high = putchar(cast(int)(value >> 8));
    assert(low >= 0 && high >= 0);
}

extern(C) int main()
{
    auto a = E5M3.from_code(0x07c); // 1.5
    auto b = E5M3.from_code(0x180); // -2
    if (explicit_product(a, b) != 0xc200 || explicit_quotient(a, b) != 0xba00)
        return 1; // Float16 -3 and -0.75. Keep these outside the grid.

    foreach (uint first; 0 .. 512)
    {
        auto left = E5M3.from_code(cast(ushort)first);
        word(grid_negate(left));
        foreach (uint second; 0 .. 512)
        {
            auto right = E5M3.from_code(cast(ushort)second);
            word(grid_add(left, right));
            word(grid_subtract(left, right));
            word(grid_equal(left, right) ? 1 : 0);
            word(grid_less(left, right) ? 1 : 0);
        }
    }
    return 0;
}
