# func_0x09a0c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080009a0c) | `0x00009a0c` |
| code size | 6 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40003000 - peripheral (r1)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x09a20` (bl @0x00009a28)


## Disassembly

```asm
  09a0c:  ldr r1, [pc, #4]                  -> peripheral
  09a0e:  str r0, [r1]                      
  09a10:  bx lr                             
  ; --- literal pool @0x09a14 (1 words) - OUTSIDE function bounds ---
  09a14:  .word 0x40003000  ; peripheral
```
