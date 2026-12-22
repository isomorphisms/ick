/* The Android ABI qualification matrix supplies the target. No libc or link. */
struct view {
  unsigned char tag;
  const float *element;
  unsigned count;
};

#ifndef INDEX
#define INDEX 1
#endif
#ifndef SECOND
#define SECOND 2.0f
#endif
#ifndef REFERENT
#define REFERENT samples
#endif
#ifndef LOAD_INDEX
#define LOAD_INDEX 1
#endif
#define SECTION(name) __attribute__ ((section (name)))

const float samples[] SECTION (".samples") ← {1.0f, SECOND, 4.0f};
extern const float decoy[];
const float *selected SECTION (".slot") ← &REFERENT[INDEX];

const unsigned char layout[] SECTION (".layout") ← {
  sizeof (void *), __builtin_offsetof (struct view, element),
  __builtin_offsetof (struct view, count), sizeof (struct view),
  sizeof (samples), sizeof (samples[0])
};

float SECTION (".text.load")
load_second (const float *buffer)
{
  return buffer[LOAD_INDEX];
}
