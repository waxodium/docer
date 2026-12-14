# Introductions {#introductions}

Welcome to BEM, a compiled programming language 
designed for binary construction.

BEM was created to make binary management programmable and reusable, 
while keeping the traditions of **hand-assembling** but just more effecient.

Unlike Assembly, which describes operations using a processor's instruction set,
BEM focuses on constructing the binary representation itself.

Despite being bare-bones, BEM is designed to be built upon layer by layer, 
allowing programmers to gradually develop higher-level abstractions without 
losing access to the low-level foundation.

# Installation

Since the BEM compiler is very small (less than 1 MB) with musl, we distribute 
it through release mirrors and releases on our [GitHub repository](https://github.com/waxodium/bem/releases).

## Building from Source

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
For more details, you can check the [README.md](https://github.com/waxodium/bem/blob/master/README.md)

# Hello, World!

```bem:hello.bem
output "hello.bin";

write(b"Hello, World!");
```

In BEM, Hello World doesn't mean printing text to a terminal. 
Instead, this program creates a binary file containing the bytes of `Hello, World!`.

BEM has no built-in Linux system calls or operating-system interfaces. Its purpose is not to run conventional applications, 
but to make binary construction programmable through a language. 
Rather than focusing on what a program does when executed, BEM focuses on what a program produces when compiled.

So if you inspect `hello.bin` file with the `xxd` linux command you will see:
```sh
$ xxd hello.bin
00000000: 4865 6c6c 6f2c 2057 6f72 6c64            Hello, World
```

::: details "But down here is the exact expected Hello World printing to the terminal with BEM:"

```bem:helloworld.bem
/*
    Demonstration of Linux x86_64 Hello World program hand-written
    in BEM.

    The image is a static ET_EXEC with one PT_LOAD segment holding two
    syscalls which is write and exit.

    2026-12-06T17:22:00+07:00

*/
output "./hello";

include "elf64.bem";


const CODE_LEN = 36;                            /* bytes emitted below */
const MSG_OFF  = ELF64_CODE_OFF + CODE_LEN;
const MSG      = "Hello, World!\n";
const MSG_LEN  = size(MSG);
const IMAGE    = MSG_OFF + MSG_LEN;

elf64_ehdr(ELF64_BASE + ELF64_CODE_OFF, ELF64_EHDR_SIZE, 1);
elf64_phdr_load(0, ELF64_BASE, IMAGE, IMAGE, ELF64_PF_R | ELF64_PF_X);

// write(1, MSG, MSG_LEN)
x86_mov_eax(X86_SYS_WRITE);
x86_mov_edi(X86_STDOUT);
x86_movabs_rsi(ELF64_BASE + MSG_OFF);
x86_mov_edx(MSG_LEN);
x86_syscall();

/* exit(0) */
x86_mov_eax(X86_SYS_EXIT);
x86_xor_edi_edi();
x86_syscall();

write(MSG);
```

```bem:elf64.bem
/*
    This elf64 library does not contain any returning value,
    everything here emit codes to produce a Linux x86_64
    image.

*/
const ELF64_BASE      = 0x400000;
const ELF64_EHDR_SIZE = 64;
const ELF64_PHDR_SIZE = 56;
const ELF64_CODE_OFF  = 0x78;       /* sizeof(Ehdr) + sizeof(Phdr) */
const ELF64_PAGE      = 0x1000;

const ELF64_PT_LOAD   = 1;
const ELF64_PF_X      = 1;
const ELF64_PF_W      = 2;
const ELF64_PF_R      = 4;

const X86_SYS_WRITE   = 1;
const X86_SYS_EXIT    = 60;
const X86_STDOUT      = 1;



fn u8(int v)  { write<1> v; }
fn u16(int v) { write<2> v; }
fn u32(int v) { write<4> v; }
fn u64(int v) { write<8> v; }



// The elf head

fn elf64_ident() {
    write(0x7F);
    write(b"ELF");
    u8(2);      /* EI_CLASS      = ELFCLASS64 */
    u8(1);      /* EI_DATA       = ELFDATA2LSB */
    u8(1);      /* EI_VERSION    = EV_CURRENT */
    u8(0);      /* EI_OSABI      = ELFOSABI_SYSV */
    u8(0);      /* EI_ABIVERSION */
    fill(7, 0); /* EI_PAD */
}

fn elf64_ehdr(int entry, int phoff, int phnum) {
    elf64_ident();
    u16(2);              /* e_type      = ET_EXEC */
    u16(0x3E);           /* e_machine   = EM_X86_64 */
    u32(1);              /* e_version   = EV_CURRENT */
    u64(entry);          /* e_entry */
    u64(phoff);          /* e_phoff */
    u64(0);              /* e_shoff     = no section headers */
    u32(0);              /* e_flags */
    u16(ELF64_EHDR_SIZE);
    u16(ELF64_PHDR_SIZE);
    u16(phnum);
    u16(64);             /* e_shentsize */
    u16(0);              /* e_shnum */
    u16(0);              /* e_shstrndx */
}



fn elf64_phdr_load(int offset, int vaddr, int filesz, int memsz, int flags) {
    u32(ELF64_PT_LOAD);
    u32(flags);
    u64(offset);         /* p_offset */
    u64(vaddr);          /* p_vaddr */
    u64(vaddr);          /* p_paddr */
    u64(filesz);         /* p_filesz */
    u64(memsz);          /* p_memsz */
    u64(ELF64_PAGE);     /* p_align */
}


// x86_64 encoder

fn x86_mov_eax(int imm)    { write(0xB8); u32(imm); }
fn x86_mov_edi(int imm)    { write(0xBF); u32(imm); }
fn x86_mov_edx(int imm)    { write(0xBA); u32(imm); }
fn x86_movabs_rsi(int imm) { write(0x48); write(0xBE); u64(imm); }
fn x86_xor_edi_edi()       { write(0x31); write(0xFF); }
fn x86_syscall()           { write(0x0F); write(0x05); }

```

:::
