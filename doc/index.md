# BEM Language Manual

## Table of Contents

- [Introduction](#introduction)
- [Definitions](#definitions)
- [Installation](#installation)
  - [Building from Source](#building-from-source)
- [Hello, World!](#hello-world)
  - [But can BEM build a real program?](#real-program)
- [Comments](#comments)
- [Bindings](#bindings)
  - [Reassignable Bindings](#rebindable)
  - [Non-reassignable Bindings](#unrebindable)
- [Type Annotations](#type-annotations)
- [String Literals](#string-literals)
- [Expressions and Operators](#expressions-and-operators)
  - [Arithmetic Operators](#arithmetic-operators)
  - [Comparison Operators](#comparison-operators)
  - [Logical Operators](#logical-operators)
  - [Bitwise Operators](#bitwise-operators)
  - [Operator Precedence](#operator-precedence)
- [Scopes](#scopes)
  - [Global Scope](#global-scope)
  - [Local Scope](#local-scope)
- [Functions](#functions)
- [Control Flow](#control-flow)
  - [Conditional Statements](#conditional-statements)
  - [Repeat Loops](#repeat-loops)
  - [While Loops](#while-loops)
  - [For Loops](#for-loops)
- [Building Binary Output](#building-binary-output)
  - [Output File](#output-file)
  - [Writing Values](#writing-values)
  - [Writing Bits](#writing-bits)
  - [Filling and Padding](#filling-and-padding)
  - [Output Position](#output-position)
  - [Alignment](#alignment)
  - [Endianness](#endianness)
  - [Working with Regions](#working-with-regions)
  - [Multi-Pass Compilation](#multi-pass-compilation)
- [Builtin Reference](#builtin-reference)
  - [Output Operations](#output-operations)
  - [Input Operations](#input-operations)
  - [Output Position, Size, and Bit Position](#output-position-size-and-bit-position)
  - [Regions](#region-builtins)
  - [Compilation Control](#compilation-control)
- [Namespaces](#namespaces)
- [Modules](#modules)
  - [Module Visibility](#module-visibility)
  - [Exporting Declarations](#exporting-declarations)
  - [Importing Declarations](#importing-declarations)
  - [Import Aliases](#import-aliases)
  - [Re-exporting Declarations](#re-exporting-declarations)
  - [Module Output](#module-output)
- [Includes](#includes)
  - [Statement Includes](#statement-includes)
  - [Expression Includes](#expression-includes)
  - [Import and Include](#import-and-include)
- [Constructing a Real Executable](#real-executable)


## Introduction {#introduction}

Welcome to BEM, a compile-time programming language designed for binary construction.

BEM was created to make binary management programmable and reusable, while keeping the traditions of **hand-assembling**, but more efficiently.

Unlike Assembly, which describes operations using a processor's instruction set, BEM focuses on constructing the binary representation itself.

There is no runtime program in BEM. The compiler runs the whole program at compile time and writes the final bytes to a file.

Despite being bare-bones, BEM is designed to be built upon layer by layer, allowing programmers to gradually develop higher-level abstractions without losing access to the low-level foundation.


## Definitions {#definitions}

::: details "Abbreviations"

| Term | Definition |
|:---|:---|
| **BEM** | A compile-time programming language designed for binary construction. |
| **Compilation** | The process of executing a BEM program and producing its output. |
| **Compiler** | The program that evaluates BEM source code and writes the resulting output. |
| **Output** | The sequence of bytes produced by a BEM program. |
| **Output file** | The destination file selected by the `output` statement. |
| **Binding** | A named association between an identifier and a value during compilation. |
| **Reassignable binding** | A binding whose value can be replaced after declaration. |
| **Non-reassignable binding** | A binding whose value cannot be replaced after declaration. |
| **Constant** | A non-reassignable binding declared with `const`. |
| **Type** | A description of the kind of value accepted by a declaration or parameter. |
| **Expression** | A combination of values, operators, and function calls that produces a result. |
| **Scope** | A region of source code that determines where declarations are visible. |
| **Lexical scope** | A scope whose visibility is determined by the structure of the source code. |
| **Function** | A named block of code that can accept arguments, execute statements, and return a value. |
| **Parameter** | A named value declared in a function's parameter list. |
| **Argument** | A value supplied when calling a function. |
| **Namespace** | A name prefix used to group related declarations. |
| **Module** | A BEM source file loaded through `import`. |
| **Export** | A declaration modifier that makes a function or constant available to other modules. |
| **Import** | An operation that loads exported declarations from another module. |
| **Include** | An operation that executes another BEM source file in the current output context or returns its emitted bytes. |
| **Byte** | A unit consisting of eight bits. |
| **Byte sequence** | An ordered sequence of bytes represented by the `bytes` type. |
| **Byte string** | A string literal prefixed with `b`, explicitly indicating byte data. |
| **Endianness** | The order in which the bytes of a multi-byte integer are arranged. |
| **Region** | A named section of output whose byte offset and size can be queried. |
| **Offset** | The byte position of a location within the output. |
| **Size** | The length of a value or region, measured in bytes where specified. |
| **Alignment** | A requirement that an output position begins at a specified boundary. |
| **Multi-pass compilation** | Repeated execution of a program to resolve values that depend on the final output layout. |
| **Binary format** | A defined organization of bytes used to represent data. |
| **Machine instruction** | A binary representation of an operation understood by a processor. |
| **Executable** | A binary file structured so that an operating system can load and execute it. |
| **Runtime** | The environment in which a generated program executes. BEM itself has no runtime program. |

:::


## Installation {#installation}

The BEM compiler is a small static executable, designed to remain lightweight.

You can obtain the source code from the [BEM GitHub repository](https://github.com/waxodium/bem).

### Building from Source {#building-from-source}

If you prefer building BEM from source, you'll need the following tools installed:

- **Zig**: For compiling the BEM compiler.
- **just**: For running the automatic build script.
- **UPX**: For compressing the resulting executable.

Once these dependencies are available, clone the repository and run the build script:

```sh
git clone --depth 1 https://github.com/waxodium/bem.git
cd bem
just
```

The build process is handled automatically by the provided `just` recipe.

For more details, see the repository's README.


## Hello, World! {#hello-world}

Let's start with a small program that writes text into a binary file.

Create a file named `hello.bem`:

```bem:hello.bem
output "hello.bin";

write(b"Hello, World!");
```

Save this to a file, and run:

```sh
bem compile hello.bem
```

You can run `bem help` to see the available commands.

Because BEM has no operating-system interfaces or syscalls, "Hello, World!" won't print anything to your terminal. Instead, it writes a raw binary file directly to your disk.

You can inspect the resulting file with the `xxd` Linux command:

```sh
$ xxd hello.bin
00000000: 4865 6c6c 6f2c 2057 6f72 6c64 21     Hello, World!
```

The output is simply a sequence of bytes. BEM does not interpret the contents as text, executable code, or any particular file format.

### But can BEM build a real program? {#real-program}

Absolutely. BEM doesn't provide operating-system functionality out of the box, but that doesn't mean you cannot build programs that use it.

By constructing the necessary binary structures and machine instructions, you can create an executable for your target platform that runs directly on the system.

A real executable needs a format the operating system recognizes, instructions the processor can execute, and a way to interact with the operating system. BEM can construct these components as binary data.

See a real [Hello World](https://github.com/waxodium/bem/tree/draft/examples) example.

The rest of this manual introduces the language features used to organize these construction processes.


## Comments {#comments}

There are two types of comments, single-line comments and multi-line comments. Both are ignored by BEM's compiler.

```bem
// Single-line comment

/*
    Multi-line comment!
*/
```

Multi-line comments cannot be nested.


## Bindings {#bindings}

Bindings associate names with values during compilation. They let you reference previously calculated values without storing anything in the generated binary.

BEM provides five binding types:

- `int[bits]` - A signed integer.
- `uint[bits]` - An unsigned integer.
- `bool` - A boolean value (`true` or `false`).
- `byte` - An 8-bit integer.
- `bytes` - A byte sequence.

The default integer width is 64 bits. The optional width specifier is available for `int` and `uint`, with a range of 1 to 64 bits.

BEM has no mutation. A reassignable binding can be given a new value, but values themselves are never modified in place.

Bindings are divided into two categories:

- [Reassignable Bindings](#rebindable)
- [Non-reassignable Bindings](#unrebindable)

### Reassignable Bindings {#rebindable}

A reassignable binding's value can be replaced after declaration. Declare one using a type followed by an identifier and, optionally, an initial value.

```bem
int x = 1;            // signed 64-bit
int<8> a = -5;        // signed 8-bit
uint<8> y = 2;        // unsigned 8-bit
bool flag = true;     // boolean
byte b = 0xAB;        // 8-bit byte
bytes buf = b"abc";   // bytes binding
```

You can replace the whole value, but cannot change part of it.

```bem
bytes buf = b"abc";
buf = b"de";          // replaces the entire value
```

The second statement replaces the value associated with `buf`. It does not modify the original byte sequence.

Compound assignment operators are available for integer bindings. They combine an arithmetic or bitwise operation with reassignment.

```bem
int count = 4;

count += 2;
count *= 3;
```

Compound assignment does not support byte sequences.

### Non-reassignable Bindings {#unrebindable}

A `const` binding cannot be reassigned after declaration. You can declare one with or without an explicit type:

```bem
const name = "BEM";   // inferred type
const size: int = 5;  // explicit type
```

Assigning a new value to either binding is an error.


## Type Annotations {#type-annotations}

BEM uses different type annotation forms depending on the declaration.

For reassignable bindings, the type comes before the identifier:

```bem
int count = 10;
uint<8> flags = 0x0F;
byte signature = 0x42;
```

For constants, the optional type comes after the identifier, separated by a colon:

```bem
const size: int = 5;
const name = "BEM";
```

Function parameters also place their type before the parameter name:

```bem
fn add(int a, int b) {
    return a + b;
}
```

Functions infer their return types automatically. Explicit return type annotations are not supported.

The available types describe the values BEM can work with during compilation. They do not declare memory layouts or runtime objects in the generated binary.


## String Literals {#string-literals}

String literals use double quotation marks.

```bem
const name = "BEM";
```

A `b` prefix explicitly indicates a byte string:

```bem
const greeting = b"Hello, World!";
```

Both forms evaluate to byte sequences. The prefix is a way to make the intended use clear, particularly when writing binary data.

String literals are useful for text embedded in output, file signatures, identifiers, and other fixed byte sequences.

BEM supports escape sequences for representing bytes that cannot be written directly in a literal:

```bem
const data = b"first\nsecond\tend\0";
```

Common escape sequences include:

- `\n` - Newline.
- `\r` - Carriage return.
- `\t` - Horizontal tab.
- `\0` - Null byte.
- `\\` - Backslash.
- `\"` - Double quotation mark.

A byte sequence can be indexed to retrieve an individual byte. Slicing produces a new byte sequence.

```bem
const signature = b"BEM";

byte first = signature[0];
bytes remaining = signature[1:3];
```

Indexing and slicing are bounds-checked.


## Expressions and Operators {#expressions-and-operators}

Expressions combine values, operators, and function calls to produce results.

```bem
int first = 10;
int second = 20;

int total = first + second;

write<1> total;
```

BEM supports arithmetic, comparison, logical, and bitwise operations. These operations are evaluated during compilation and can be used to calculate values before writing them into the output.

### Arithmetic Operators {#arithmetic-operators}

Arithmetic operators operate on integer values.

```bem
int sum = 10 + 5;
int difference = 10 - 5;
int product = 10 * 5;
int quotient = 10 / 5;
int remainder = 10 % 3;
```

The supported arithmetic operators are:

- `+` - Addition.
- `-` - Subtraction.
- `*` - Multiplication.
- `/` - Division.
- `%` - Remainder.

Arithmetic operators require integer operands. In particular, `+` does not concatenate byte sequences.

### Comparison Operators {#comparison-operators}

Comparison operators compare values and produce boolean results.

```bem
bool equal = 10 == 10;
bool different = 10 != 5;
bool smaller = 5 < 10;
bool larger = 10 > 5;
```

The supported operators are `==`, `!=`, `<`, `>`, `<=`, and `>=`.

### Logical Operators {#logical-operators}

Logical operators combine boolean expressions.

```bem
bool both = true && false;
bool either = true || false;
bool inverted = !true;
```

The supported logical operators are:

- `&&` - Logical AND.
- `||` - Logical OR.
- `!` - Logical NOT.

Logical AND and OR use short-circuit evaluation. The right-hand expression is evaluated only when necessary to determine the result.

### Bitwise Operators {#bitwise-operators}

Bitwise operators operate on the individual bits of integer values. They are particularly useful when working with packed fields and flags.

```bem
int flags = 0x0F;

int masked = flags & 0x03;
int combined = flags | 0x10;
int toggled = flags ^ 0x02;
int shifted = flags << 2;
```

The supported bitwise operators are:

- `&` - Bitwise AND.
- `|` - Bitwise OR.
- `^` - Bitwise XOR.
- `~` - Bitwise complement.
- `<<` - Left shift.
- `>>` - Right shift.

### Operator Precedence {#operator-precedence}

Operators are evaluated according to the following precedence, from lowest to highest:

| Precedence | Operators |
|:---|:---|
| 1 | `\|\|` |
| 2 | `&&` |
| 3 | `\|` |
| 4 | `^` |
| 5 | `&` |
| 6 | `==` `!=` |
| 7 | `<` `>` `<=` `>=` |
| 8 | `<<` `>>` |
| 9 | `+` `-` |
| 10 | `*` `/` `%` |
| 11 | Unary `!` `~` `+` `-` |

Parentheses can make the intended evaluation order explicit.

```bem
int result = (2 + 3) * 4;
```

BEM also supports compound assignment operators for integer bindings:

```bem
int flags = 0x0F;

flags += 1;
flags &= 0xFF;
flags <<= 1;
```

The available compound assignment operators are `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, and `>>=`.

Compound assignment replaces the binding's value with the result of the operation. It does not modify the value in place.


## Scopes {#scopes}

BEM uses lexical scopes. Names are visible according to the structure of the source code.

A scope determines where a declaration can be accessed and how long its name remains available during compilation.

### Global Scope {#global-scope}

The top-level program scope is the global scope. Bindings and functions declared there are globally visible within the file.

Global bindings are visible after their declaration. A function can read a global binding and reassign it if the binding is reassignable. Fixed bindings cannot be reassigned.

Top-level functions can be called before their definitions. Global declarations must have unique names. Declaring two bindings or functions with the same name is an error.

```bem
int x = 1;

increment();
write<1> x;         // 2

fn increment() {
    x = x + 1;
}
```

### Local Scope {#local-scope}

A block `{ ... }` creates a new local scope. `if`, `else if`, `else`, `repeat`, `while`, `for`, `region`, and function bodies also create scopes.

A scope can access bindings from its enclosing scopes. An outer binding can be reassigned from an inner scope if it is reassignable. Fixed bindings cannot be reassigned.

A declaration cannot reuse a name that is already visible in an enclosing scope. This restriction also applies to names declared in the same scope. Attempting to declare an existing name is an error.

When a scope ends, its local bindings are no longer visible.

A `for` loop has its own scope, which includes its initializer, condition, step, and body. Each `if`, `else if`, and `else` block also has its own scope.

Functions can access outer bindings only when those bindings are still in scope at the call site. BEM does not support escaping closures.

```bem
int x = 1;

{
    x = 2;          // reassigns the outer binding
    int y = 3;      // local to this scope
}

write<1> x;         // 2
// y is no longer visible here
```

Scopes organize declarations during compilation. They do not correspond to memory regions in the generated binary.


## Functions {#functions}

Functions are named blocks of code that can be called from other parts of a program. They are declared with `fn`.

```bem
fn add(int a, int b) {
    return a + b;
}
```

Each parameter has a type keyword before its name. Parameters receive their arguments by value. A parameter can be reassigned inside the function without changing the original binding supplied by the caller.

A function returns a value with `return`.

```bem
fn square(int x) {
    return x * x;
}
```

There is no return type annotation. Functions infer their return types automatically. If a function reaches its end without returning a value, its result is integer zero.

Call a function by writing its name followed by arguments in parentheses.

```bem
int result = square(4);    // 16
```

A function can also perform output operations directly:

```bem
fn greet(bytes name) {
    write(b"Hello, ");
    write(name);
}

greet(b"world");
```

Functions are useful for separating binary construction into reusable operations. A function can calculate values, write output, or combine both responsibilities.

A function declared without `export` is private to its module. Use `export` to make it available to other modules.

```bem
export fn add(int a, int b) {
    return a + b;
}
```


## Control Flow {#control-flow}

Control flow determines which statements execute during compilation. Conditions select between construction paths, while loops generate repeated output.

### Conditional Statements {#conditional-statements}

Use `if`, `else if`, and `else` to select a block based on a condition.

```bem
if (x > 0) {
    write<1> 1;
} else if (x == 0) {
    write<1> 0;
} else {
    write<1> 2;
}
```

Only the selected branch executes.

### Repeat Loops {#repeat-loops}

`repeat` executes a block a specified number of times.

```bem
repeat(4) {
    write<1> 0xFF;
}
```

The count is evaluated before the loop begins. A negative count is an error.

### While Loops {#while-loops}

A `while` loop continues as long as its condition is true.

```bem
int i = 0;

while (i < 4) {
    write<1> i;
    i = i + 1;
}
```

The condition is evaluated before each iteration.

### For Loops {#for-loops}

A `for` loop combines initialization, a condition, and a step expression.

```bem
for (int i = 0; i < 4; i += 1) {
    write<1> i;
}
```

The initializer executes once. The condition is checked before each iteration, and the step expression executes after each iteration.

The initializer can be omitted. When omitted, the loop variable starts at zero.

```bem
for (; i < 4; i += 1) {
    write<1> i;
}
```

The initializer, condition, step, and body share the loop's scope.

BEM does not provide `break` or `continue`. Loop execution is subject to the compiler's execution limit.


## Building Binary Output {#building-binary-output}

BEM provides operations for writing data and controlling its position in the output. Together, they form the foundation for constructing binary layouts.

The output is a sequence of bytes. Every write operation contributes to that sequence, while position operations determine where subsequent data is placed.

Understanding the output position is important when constructing formats with headers, payloads, reserved fields, and alignment requirements.

### Output File {#output-file}

Use `output` to select the destination file.

```bem
output "out.bin";
```

The `output` statement must appear first in the selected file.

If no output path is specified, the compiler uses its default output naming behavior.

The output statement belongs to the selected source file. An output declaration inside an included source file does not change the destination.

### Writing Values {#writing-values}

`write` appends a value to the output.

It accepts either an integer byte value or a byte sequence.

```bem
output "out.bin";

write<1> 0x41;
write(b"DEF");
```

An integer written without a width must fit within one byte. Its value must be between `0` and `255`.

For integers that occupy more than one byte, use a width parameter:

```bem
write<2> 0x1234;
write<4> 0x12345678;
```

The width specifies how many bytes are written. The value is truncated to the requested width.

The byte order of multi-byte writes depends on the current endianness.

A byte sequence is written directly, without integer conversion:

```bem
write(b"Hello");
```

This makes `write` useful for both structured integer fields and literal binary data.

### Writing Bits {#writing-bits}

Not every binary format stores its fields on byte boundaries. Some formats pack multiple values into individual bytes.

`writebits<N>` writes a specified number of bits from an integer value.

```bem
writebits<3> 0b101;
writebits<5> 0b11010;
```

The bits are written most-significant-bit first.

Unlike fixed-width integer writes, bit writes are independent of the current endianness.

Consecutive bit writes can share a byte:

```bem
writebits<3> 0b101;
writebits<5> 0b11010;
```

Together, these writes produce one complete byte.

When a bit write does not complete a byte, the remaining bits stay pending. They are committed when a byte-oriented operation requires the output to return to a byte boundary, or when `flush()` is called.

A partially filled final byte is padded with zero bits on the right when committed.

### Filling and Padding {#filling-and-padding}

Sometimes a binary layout contains reserved space or repeated values.

`fill(count, byte)` writes a byte value repeatedly.

```bem
fill(8, 0xFF);
```

This writes eight bytes, each containing `0xFF`.

`pad(position)` advances the output to an absolute byte position. Any newly created space is filled with zeroes.

```bem
pad(16);
```

If the output is already at or beyond the requested position, `pad` does nothing.

Padding is useful when a format reserves a fixed-size header or requires data to begin at a known location.

### Output Position {#output-position}

BEM maintains a current output position. Most write operations append data at this position and advance it.

`seek(position)` sets the current output position to an absolute byte position.

```bem
write(b"HEAD");
seek(0);
```

Unlike padding, seeking can move backward. Writing after moving backward overwrites existing output.

When seeking forward beyond the current output, the gap is filled with zeroes.

`skip(count)` moves forward relative to the current position.

```bem
skip(8);
```

The skipped space is filled with zeroes.

These operations serve different purposes:

- `pad` moves to an absolute position without moving backward.
- `seek` moves to an absolute position and can move backward.
- `skip` advances by a relative number of bytes.

This distinction is useful when constructing a binary file whose fields are not emitted in their final order.

For example, a program can reserve space for a header, write a payload, and return to the beginning to fill in the header later.

```bem
output "reserved.bin";

skip(8);

write(b"DATA");

seek(0);
write(b"HEADER!!");
```

### Alignment {#alignment}

Many binary formats require data to begin at a particular boundary.

`align(n)` advances the output to the next byte position divisible by `n`.

```bem
write(b"A");
align(4);
write(b"B");
```

The output position after `align(4)` is a multiple of four bytes.

Any space inserted by alignment is filled with zeroes.

The alignment value must be positive.

For bit-level layouts, use `alignto<N>` instead:

```bem
writebits<3> 0b101;
alignto<8>;
```

`alignto<N>` aligns the current bit position to a multiple of `N` bits. Any inserted bits are zero.

Alignment is useful for formats that require fields, sections, or structures to begin at specific boundaries.

### Endianness {#endianness}

Endianness determines the order in which the bytes of a multi-byte integer are written.

BEM supports little-endian and big-endian output.

Use `endian` to select the byte order:

```bem
endian little;
```

Or:

```bem
endian big;
```

For example, writing `0x1234` as a 16-bit value produces different byte sequences:

| Endianness | Output bytes |
|:---|:---|
| Little-endian | `34 12` |
| Big-endian | `12 34` |

Endianness affects fixed-width integer writes and reads. It does not change the order of bits written by `writebits`.

Changing endianness commits any pending output bits first.

### Working with Regions {#working-with-regions}

A region marks a named section of output. BEM records its byte offset and size when the region closes.

```bem
region head {
    write(b"HI");
}
```

Use `offset(region)` and `size(region)` to retrieve the recorded values.

```bem
region head {
    write(b"HI");
}

write<1> offset(head); // 0
write<1> size(head);   // 2
```

A region is useful when the layout of one part of a file depends on another part.

For example, a file header may need to contain the location and length of a payload that appears later.

```bem
output "image.bin";
endian little;

write<4> offset(payload);
write<4> size(payload);

region payload {
    write(b"DATA");
}
```

The header is written before the payload, but its fields depend on the payload's final location and size.

BEM resolves these values through multi-pass compilation.

Regions can be nested, and each region records its own offset and size. Region boundaries are byte-aligned; pending output bits are committed when entering and leaving a region.


### Multi-Pass Compilation {#multi-pass-compilation}

Some binary layouts contain values that depend on positions or sizes that are not known until later in the output.

For example, a file header may contain the offset of a payload that is written after the header. Calculating that offset manually can become difficult when the layout changes.

Regions allow BEM to record these values during compilation.

The compiler executes the program in multiple passes. Each pass starts with a fresh output buffer, executes the source again, and records the regions it encounters. BEM compares the resulting region layout with the previous pass.

Compilation stops when the region names, offsets, and sizes no longer change. BEM allows up to eight passes. If the layout does not stabilize within that limit, the compiler reports a warning and uses the last pass.

This allows a program to calculate layout-dependent values without manually maintaining every offset.

## Builtin Reference {#builtin-reference}

BEM's builtins provide the operations used to construct and inspect binary data during compilation.

They are grouped by purpose so that related operations can be understood together.

### Output Operations {#output-operations}

| Builtin | Description |
|:---|:---|
| `write(value)` | Writes a byte value or byte sequence. |
| `write<N>` | Writes an integer using `N` bytes. |
| `writebits<N>` | Writes `N` bits from an integer, most-significant-bit first. |
| `fill(count, byte)` | Writes a byte value repeatedly. |
| `pad(position)` | Advances to an absolute byte position, filling with zeroes. |
| `seek(position)` | Sets the absolute output byte position. |
| `skip(count)` | Advances the output position by a relative number of bytes. |
| `align(n)` | Aligns the output position to a multiple of `n` bytes. |
| `alignto<N>` | Aligns the bit position to a multiple of `N` bits. |
| `endian little` | Selects little-endian byte order. |
| `endian big` | Selects big-endian byte order. |
| `flush()` | Commits any pending partial output byte. |

#### `write(value)`

Writes a byte value or a byte sequence.

An integer value must be between `0` and `255`.

A byte sequence is copied directly into the output.

#### `write<N>`

Writes an integer using a specified number of bytes.

The width must be between `0` and `8`. The integer is truncated to the requested width.

The current endianness determines the byte order for multi-byte writes.

A width of zero writes nothing and does not commit pending bits.

#### `writebits<N>`

Writes a specified number of bits from an integer.

The width must be between `0` and `64`. Bits are written most-significant-bit first, independently of endianness.

A width of zero writes nothing.

#### `fill(count, byte)`

Writes `count` copies of `byte`.

The count must not be negative, and the byte value must be between `0` and `255`.

#### `pad(position)`

Moves the output position forward to an absolute byte position.

If the requested position is ahead of the current output, the gap is filled with zeroes. It does not move backward.

#### `seek(position)`

Sets the absolute output byte position.

Moving forward fills the gap with zeroes. Moving backward allows subsequent writes to overwrite existing bytes.

#### `skip(count)`

Advances the output position by a relative number of bytes. The newly skipped space is zero-filled.

#### `align(n)`

Aligns the output position to a multiple of `n` bytes.

The alignment value must be positive.

#### `alignto<N>`

Aligns the output bit position to a multiple of `N` bits.

The alignment value must be positive. Any inserted bits are zero.

#### `endian`

Selects the byte order for fixed-width integer operations.

The supported values are `little` and `big`.

Changing the byte order commits pending output bits first.

#### `flush()`

Commits a pending partial output byte.

If the pending byte is not full, the remaining bits are padded with zeroes on the right.

Returns the resulting output byte position.

### Input Operations {#input-operations}

Input operations read data from the input resource established by an input include.

| Builtin | Description |
|:---|:---|
| `read<N>` | Reads an integer using `N` bytes. |
| `readbits<N>` | Reads `N` bits, most-significant-bit first. |
| `readat(position, count)` | Reads bytes at an absolute position without moving the input cursor. |
| `readseek(position)` | Sets the input byte position. |
| `readtell()` | Returns the current input byte position. |

#### `read<N>`

Reads an integer using a specified number of bytes.

The width must be between `1` and `8`.

The current endianness determines how the bytes are interpreted.

This operation reads on a byte boundary. Any partially consumed input bits are discarded before the read.

Reading beyond the available input is an error.

#### `readbits<N>`

Reads a specified number of bits.

The width must be between `0` and `64`. Bits are read most-significant-bit first and are independent of endianness.

Unlike `read<N>`, this operation does not automatically align to a byte boundary.

A width of zero returns zero.

#### `readat(position, count)`

Reads a byte sequence beginning at an absolute input position.

The input cursor is not changed.

The requested range must be within the available input.

#### `readseek(position)`

Sets the input cursor to an absolute byte position.

The position must be within the input resource. Changing the byte position clears the partial bit position.

#### `readtell()`

Returns the current input byte position.

It reports the byte position and does not include a partially consumed bit position.

### Output Position, Size, and Bit Position {#output-position-size-and-bit-position}

These builtins report the current state of the output buffer.

| Builtin | Description |
|:---|:---|
| `tell()` | Returns the current output byte position. |
| `bittell()` | Returns the current output bit position, including pending bits. |
| `size()` | Returns the current output byte length. |
| `size(bytesValue)` | Returns the length of a byte sequence. |
| `size(region)` | Returns the recorded size of a region. |
| `offset(region)` | Returns the recorded starting byte position of a region. |
| `seekbits(position)` | Sets the absolute output bit position. |

#### `tell()`

Returns the current output byte position.

It reports the byte position rather than the total number of bits written.

#### `bittell()`

Returns the current output bit position, including any bits that have not yet completed a byte.

This is useful when constructing formats with fields that cross byte boundaries.

#### `size()`

Returns the current length of the output buffer in bytes.

#### `size(bytesValue)`

Returns the number of bytes in a byte sequence.

```bem
const signature = b"BEM";

write<1> size(signature);
```

#### `size(region)`

Returns the recorded byte length of a region.

#### `offset(region)`

Returns the starting byte position of a region.

An argument is required. Calling `offset()` without a region is an error.

#### `seekbits(position)`

Sets the absolute output bit position.

Moving forward fills the intervening bits with zeroes. Moving backward rewinds the output position and discards pending bits.

### Regions {#region-builtins}

| Builtin | Description |
|:---|:---|
| `region name { ... }` | Marks a named section of output. |
| `offset(region)` | Returns the starting byte position. |
| `size(region)` | Returns the region's byte length. |

Region names must be unique within a compilation pass.

Regions can be nested. Their boundaries are byte-aligned, and pending bits are committed when entering and leaving a region.

### Compilation Control {#compilation-control}

#### `abort(message)`

Terminates compilation with the supplied message.

```bem
if (version != 1) {
    abort("Unsupported version");
}
```

This is useful when a program encounters an invalid configuration or a value that cannot be represented by the intended binary format.


## Namespaces {#namespaces}

A namespace groups related declarations under a shared name. Declare one with `as`.

```bem
as Math {
    fn add(int a, int b) {
        return a + b;
    }

    const name = "BEM";
}
```

Top-level declarations inside the namespace receive its name as a prefix. Access them using dot syntax:

```bem
write<1> Math.add(2, 3);
write(Math.name);
```

A namespace is a name prefix, not an object. It does not create a runtime value.

Declarations inside nested blocks remain local and keep their bare names. Sibling members can refer to one another without the namespace prefix.

Namespaces can also be nested:

```bem
as Binary {
    as ELF {
        const magic = b"\x7FELF";
    }
}

write(Binary.ELF.magic);
```

Namespace declarations execute at their position in the source and share the enclosing scope.


## Modules {#modules}

A module is a `.bem` file loaded with `import`. Only exported declarations are visible to importing files.

Modules provide a way to organize reusable functions and constants without executing their output in the importing file's output context.

### Module Visibility {#module-visibility}

`export` makes a function or constant publicly accessible to other modules. Declarations without `export` remain private.

Exported declarations can access private declarations in their own module.

An imported name becomes available from the import statement onward, within the scope where it appears.

### Exporting Declarations {#exporting-declarations}

Create a file named `hello.bem`:

```bem:hello.bem
export fn hello() {
    write(b"Hello, World!\n");
}
```

The `hello` function is available to other modules because it is exported.

A module can also export constants:

```bem:math.bem
export const base = 10;

fn double(int value) {
    return value * 2;
}

export fn calculate(int value) {
    return double(value) + base;
}
```

Private declarations remain accessible to exported declarations inside the same module.

### Importing Declarations {#importing-declarations}

Use `import` to bring exported declarations into the current scope.

```bem:main.bem
output "hello.bin";

import { hello } from "./hello.bem";

hello();
```

You can import multiple declarations from one module:

```bem
import { calculate, base } from "./math.bem";
```

An import only makes the requested exported declarations available. Private declarations cannot be imported directly.

### Import Aliases {#import-aliases}

Different modules may export declarations with the same name. Use `as` to assign an alias and avoid naming conflicts.

```bem
import { value } as A from "./module_a.bem";
import { value } as B from "./module_b.bem";

write<1> A.value;
write<1> B.value;
```

An alias provides a namespace for the imported declarations.

### Re-exporting Declarations {#re-exporting-declarations}

A module can import declarations and re-export them, making them available through its own interface.

This allows modules to provide a smaller public interface over several internal modules.

A module can also be imported more than once, provided the imported names do not collide in the receiving scope.

Importing two declarations with the same unqualified name into one scope is an error.

### Module Output {#module-output}

A module's top-level statements execute in an isolated context. Any output produced there is discarded and is not passed to the importing file.

A module has its own output buffer, bindings, functions, regions, and input context.

This allows modules to contain top-level code without unintentionally adding bytes to the importer's output.

Exported functions retain their module context, including access to private declarations within that module.

Modules can import other modules. Circular module imports are errors.


## Includes {#includes}

`include` executes another BEM source file. Unlike `import`, it does not load exported declarations. It executes the included file as part of the current output construction process.

An include is useful when source files should contribute to the same binary output or when binary data needs to be loaded into a value.

### Statement Includes {#statement-includes}

The statement form executes another BEM source file in the current context.

```bem
include "header.bem";
```

Output produced by the included file contributes to the current output.

Declarations from the included file become available after the include statement.

Paths are resolved relative to the file containing the include. Nested includes are supported.

Circular source includes are errors.

An included file shares the current output buffer and position. Its `output` declaration does not change the selected output file.

### Expression Includes {#expression-includes}

The expression form returns data from another file as a `bytes` value.

```bem
bytes data = include("header.bin");
```

When the path refers to a non-BEM file, the file is loaded as bytes and becomes the input resource for input operations.

The returned byte sequence can be used like any other `bytes` value.

```bem
bytes header = include("header.bin");

write(header);
```

When the path refers to a `.bem` source file, the compiler evaluates it as an isolated module and returns its emitted output as bytes.

This form does not contribute the module's output directly to the current output buffer.

### Import and Include {#import-and-include}

The two operations serve different purposes:

| `import` | `include` |
|:---|:---|
| Loads a module | Executes another source file |
| Makes exported declarations available | Makes included declarations available after the include statement |
| Keeps module output isolated | Contributes output to the current context when used as a statement |
| Supports aliases and re-exports | Can return emitted bytes as a value |
| Uses an isolated module context | Shares the current context in statement form |


## Constructing a Real Executable {#real-executable}

The first Hello World example produced a file containing text, not a program the operating system could execute.

To build an executable, BEM must construct the structures expected by the target platform.

For Linux on x86-64, that means producing an ELF file containing the required metadata and machine instructions. The instructions must implement the desired behavior, including communicating with the operating system to write text to the terminal.

These components are all binary data. BEM can construct them using the output operations, expressions, functions, and layout features covered in this manual.

The process can be organized into reusable layers:

- **Binary encoding:** Operations for constructing individual fields, bytes, and bit sequences.
- **Executable format:** Structures required by the target operating system, such as ELF headers.
- **Architecture encoding:** Machine instructions for the target processor.
- **Higher-level interfaces:** Functions that make common instructions and structures easier to construct.

Each layer builds upon the previous one. The result is still an ordinary binary file, independent of the BEM compiler once generated.

See the [BEM examples](https://github.com/waxodium/bem/tree/draft/examples) for a real executable Hello World program.
