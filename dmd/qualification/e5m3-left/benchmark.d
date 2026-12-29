module benchmark;
import icky.imprecise : E5M3, Float16;
import icky.experimental.e5m3_left;
import core.stdc.stdlib : malloc, free;
import core.stdc.stdio : printf;
import core.sys.posix.time : timespec, clock_gettime, CLOCK_MONOTONIC;
nothrow @nogc:

struct RightE5M3
{
    nothrow @nogc:
    E5M3 value;
    static RightE5M3 from_code(ushort code)
    {
        RightE5M3 result; result.value = E5M3.from_code(code); return result;
    }
    ushort code() const { return value.code(); }
    ushort storage() const { return code(); }
    Float16 widen() const { return Float16.from_code(cast(ushort)(code() << 7)); }
    static RightE5M3 narrow(Float16 half)
    {
        return from_code(narrow_half_to_right(half).code());
    }
    RightE5M3 opBinary(string op)(RightE5M3 other) const if(op == "+")
    {
        return from_code((value + other.value).code());
    }
}

ulong now()
{
    timespec stamp;
    assert(clock_gettime(CLOCK_MONOTONIC, &stamp) == 0);
    return cast(ulong)stamp.tv_sec * 1_000_000_000u + stamp.tv_nsec;
}

// Separate instantiations permit inspection of layout-specific instructions.
pragma(inline, false)
ulong kernel(T, uint mode)(T* input, T* output, uint length)
{
    ulong checksum;
    foreach (uint index; 0 .. length)
    {
        auto a = input[index];
        static if (mode == 0) checksum += a.storage();
        else static if (mode == 1) checksum += a.widen().code();
        else static if (mode == 2)
            checksum += (a + input[(index + 1) % length]).storage();
        else static if (mode == 3)
        {
            // Defined 32 additions, always requantized, including overflow.
            auto increment = T.from_code(1);
            foreach (uint iteration; 0 .. 32u) a = a + increment;
            output[index] = a; checksum += a.storage();
        }
        else static if (mode == 4)
        {
            auto half = a.widen() * input[(index + 1) % length].widen();
            auto product = T.narrow(half);
            output[index] = product; checksum += product.storage();
        }
        else
        {
            auto converted = T.narrow(a.widen());
            output[index] = converted; checksum += converted.storage();
        }
    }
    return checksum;
}

void measure(T, uint mode)(const(char)* name, uint length, uint sample)
{
    auto input = cast(T*)malloc(length * T.sizeof);
    auto output = cast(T*)malloc(length * T.sizeof);
    assert(input !is null && output !is null);
    foreach (uint index; 0 .. length)
        input[index] = T.from_code(cast(ushort)(1u + ((index * 37u) % 240u)));
    auto expected = kernel!(T, mode)(input, output, length); // warm, consume stores
    ulong begin = now();
    auto observed = kernel!(T, mode)(input, output, length);
    ulong elapsed = now() - begin;
    assert(observed == expected);
    static if (mode != 0 && mode != 1 && mode != 2)
    {
        ulong stored;
        foreach (uint index; 0 .. length) stored += output[index].storage();
        assert(stored == observed);
    }
    static if (is(T == LeftE5M3) && mode != 1) observed >>= 7;
    printf("%s\t%u\t%u\t%u\t%llu\t%llu\n", name, mode, length,
           sample, elapsed, observed);
    free(output); free(input);
}

// Six half inputs per lower code. Neither sign is privileged.
ushort tie_input(uint position)
{
    uint offset = position % 6;
    uint sign = offset >= 3 ? 0x8000 : 0;
    uint lower = (position / 6) % 248;
    return cast(ushort)(sign | ((lower << 7) + 63 + offset % 3));
}

pragma(inline, false)
ulong convert_half(T)(Float16* input, T* output, uint length)
{
    ulong checksum;
    foreach (uint index; 0 .. length)
    {
        output[index] = T.narrow(input[index]);
        checksum += output[index].storage();
    }
    return checksum;
}

void measure_ties(T)(const(char)* name, uint length, uint sample)
{
    auto input = cast(Float16*)malloc(length * Float16.sizeof);
    auto output = cast(T*)malloc(length * T.sizeof);
    assert(input !is null && output !is null);
    foreach (uint index; 0 .. length)
        input[index] = Float16.from_code(tie_input(index));
    auto warm = convert_half(input, output, length);
    auto begin = now();
    auto observed = convert_half(input, output, length);
    auto elapsed = now() - begin;
    assert(warm == observed);
    ulong logical;
    foreach (uint index; 0 .. length)
    {
        uint lower = (index / 6) % 248;
        uint side = index % 3;
        uint code = side == 0 ? lower : side == 2 ? lower + 1 : lower + (lower & 1);
        if (index % 6 >= 3) code |= 256;
        assert(output[index].code() == code);
        logical += code;
    }
    static if (is(T == LeftE5M3)) observed >>= 7;
    assert(observed == logical);
    printf("%s\t6\t%u\t%u\t%llu\t%llu\n", name, length, sample, elapsed, logical);
    free(output); free(input);
}

// Full 32-term dots. Inputs have exponent field 14 or 15, so each
// coefficient is an exact multiple of 1/16. Binary16 holds every product
// exactly; a binary32 sum of 32 products is also exact on this domain.
enum uint width = 32;
pragma(inline, false)
ulong dot_products(T)(T* left, T* right, T* output, uint elements)
{
    ulong checksum;
    foreach (uint block; 0 .. elements / width)
    {
        float sum = 0;
        foreach (uint term; 0 .. width)
        {
            uint position = block * width + term;
            auto product = left[position].widen() * right[position].widen();
            sum += product.to_float();
        }
        output[block] = T.narrow(Float16.from_float(sum));
        checksum += output[block].storage();
    }
    return checksum;
}

int sixteenths(ushort code)
{
    uint exponent = (code >> 3) & 31;
    assert(exponent == 14 || exponent == 15);
    int units = (8 + (code & 7)) << (exponent - 14);
    return code & 256 ? -units : units;
}

void measure_dots(T)(const(char)* name, uint elements, uint sample)
{
    assert(elements % width == 0);
    auto left = cast(T*)malloc(elements * T.sizeof);
    auto right = cast(T*)malloc(elements * T.sizeof);
    auto output = cast(T*)malloc(elements / width * T.sizeof);
    assert(left !is null && right !is null && output !is null);
    uint state = 17 + sample;
    foreach (uint index; 0 .. elements)
    {
        state = state * 1664525u + 1013904223u;
        left[index] = T.from_code(cast(ushort)(112 + ((state >> 16) & 0x10f)));
        state = state * 1664525u + 1013904223u;
        right[index] = T.from_code(cast(ushort)(112 + ((state >> 16) & 0x10f)));
    }
    auto warm = dot_products(left, right, output, elements);
    auto begin = now();
    auto observed = dot_products(left, right, output, elements);
    auto elapsed = now() - begin;
    assert(warm == observed);
    ulong logical;
    foreach (uint block; 0 .. elements / width)
    {
        int exact = 0;
        foreach (uint term; 0 .. width)
        {
            uint position = block * width + term;
            exact += sixteenths(left[position].code()) * sixteenths(right[position].code());
        }
        // Use the established independent binary32 codec after explicit half rounding.
        float rounded = Float16.from_float(exact * (1.0f / 256.0f)).to_float();
        ushort expected = E5M3.from_float(rounded).code();
        assert(output[block].code() == expected);
        logical += expected;
    }
    static if (is(T == LeftE5M3)) observed >>= 7;
    assert(observed == logical);
    printf("%s\t7\t%u\t%u\t%llu\t%llu\n", name, elements, sample, elapsed, logical);
    free(output); free(right); free(left);
}

extern(C) int main()
{
    printf("layout\tkernel\telements\tsample\tnanoseconds\tlogical_checksum\n");
    foreach (uint sample; 0 .. 7u)
    {
        if (sample & 1u)
        {
            measure_ties!LeftE5M3("left", 1488 * 256, sample);
            measure_ties!RightE5M3("right", 1488 * 256, sample);
            measure_dots!LeftE5M3("left", 524288, sample);
            measure_dots!RightE5M3("right", 524288, sample);
        }
        else
        {
            measure_ties!RightE5M3("right", 1488 * 256, sample);
            measure_ties!LeftE5M3("left", 1488 * 256, sample);
            measure_dots!RightE5M3("right", 524288, sample);
            measure_dots!LeftE5M3("left", 524288, sample);
        }
    }
    foreach (uint length; [256u, 16384u, 1048576u])
        foreach (uint sample; 0 .. 7u)
            static foreach (uint mode; 0 .. 6u)
            {
                // Alternate order to limit systematic thermal/order bias.
                if (sample & 1u)
                {
                    measure!(LeftE5M3, mode)("left", length, sample);
                    measure!(RightE5M3, mode)("right", length, sample);
                }
                else
                {
                    measure!(RightE5M3, mode)("right", length, sample);
                    measure!(LeftE5M3, mode)("left", length, sample);
                }
            }
    // 64 MiB input exceeds the observed host's 32 MiB L3. Output-bearing
    // kernels have a 128 MiB working set. The 32-add kernel is separately
    // measured above; this tier isolates memory pressure in streaming paths.
    foreach (uint sample; 0 .. 3u)
        static foreach (uint mode; [0u, 1u, 2u, 4u, 5u])
        {
            if (sample & 1u)
            {
                measure!(LeftE5M3, mode)("left", 33554432u, sample);
                measure!(RightE5M3, mode)("right", 33554432u, sample);
            }
            else
            {
                measure!(RightE5M3, mode)("right", 33554432u, sample);
                measure!(LeftE5M3, mode)("left", 33554432u, sample);
            }
        }
    return 0;
}
