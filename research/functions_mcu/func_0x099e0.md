# func_0x099e0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800099e0) | `0x000099e0` |
| code size | 10 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40003000 - peripheral (r1)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x09a20` (bl @0x00009a3c)


## Disassembly

```asm
  099e0:  movw r0, #0xcccc                  
  099e4:  ldr r1, [pc, #4]                  -> peripheral
  099e6:  str r0, [r1]                      
  099e8:  bx lr                             
  ; --- literal pool @0x099ec (1 words) - OUTSIDE function bounds ---
  099ec:  .word 0x40003000  ; peripheral
```
