module emitted;

import icky.imprecise;

nothrow @nogc:
extern(C) int putchar(int value);

private void word(uint value)
{
    assert(value < 512);
    int low = putchar(cast(int)(value & 255));
    int high = putchar(cast(int)(value >> 8));
    assert(low >= 0 && high >= 0);
}

extern(C) int main()
{
    foreach (uint first; 0 .. 512)
    {
        auto left = E5M3.from_code(cast(ushort)first);
        word((-left).code());
        foreach (uint second; 0 .. 512)
        {
            auto right = E5M3.from_code(cast(ushort)second);
            word((left + right).code());
            word((left - right).code());
            word(left.equal(right) ? 1 : 0);
            word(left.less(right) ? 1 : 0);
        }
    }
    return 0;
}
