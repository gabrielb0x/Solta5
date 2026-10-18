# func_0x062d4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800062d4) | `0x000062d4` |
| code size | 14 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40022000 - peripheral (r0)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x07e98` (bl @0x00007ec4)
- `func_0x0a960` (bl @0x0000aa02)
- `func_0x0aa18` (bl @0x0000aaba)


## Disassembly

```asm
  062d4:  ldr r0, [pc, #0xc]                -> peripheral
  062d6:  ldr r0, [r0, #0x10]               
  062d8:  orr r0, r0, #0x80                 
  062dc:  ldr r1, [pc, #4]                  -> peripheral
  062de:  str r0, [r1, #0x10]               
  062e0:  bx lr                             
  ; --- literal pool @0x062e4 (1 words) - OUTSIDE function bounds ---
  062e4:  .word 0x40022000  ; peripheral
```
