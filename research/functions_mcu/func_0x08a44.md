# func_0x08a44

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080008a44) | `0x00008a44` |
| code size | 8 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000f64 — RAM (r0)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x1337c` (bl @0x000133d4)


## Disassembly

```asm
  08a44:  ldr r0, [pc, #4]                  -> RAM
  08a46:  ldr.w r0, [r0, #6]                
  08a4a:  bx lr                             
  ; --- literal pool @0x08a4c (1 words) - OUTSIDE function bounds ---
  08a4c:  .word 0x20000f64  ; RAM
```
