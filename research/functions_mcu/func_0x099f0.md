# func_0x099f0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800099f0) | `0x000099f0` |
| code size | 10 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40003000 - peripheral (r1)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x09a18` (bl @0x00009a1a)
- `func_0x09a20` (bl @0x00009a38)


## Disassembly

```asm
  099f0:  movw r0, #0xaaaa                  
  099f4:  ldr r1, [pc, #4]                  -> peripheral
  099f6:  str r0, [r1]                      
  099f8:  bx lr                             
  ; --- literal pool @0x099fc (1 words) - OUTSIDE function bounds ---
  099fc:  .word 0x40003000  ; peripheral
```
