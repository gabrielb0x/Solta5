# func_0x05cc0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080005cc0) | `0x00005cc0` |
| code size | 10 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40003000 - peripheral (r1)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x110fc` (bl @0x0001117a)


## Disassembly

```asm
  05cc0:  movw r0, #0xaaaa                  
  05cc4:  ldr r1, [pc, #4]                  -> peripheral
  05cc6:  str r0, [r1]                      
  05cc8:  bx lr                             
  ; --- literal pool @0x05ccc (1 words) - OUTSIDE function bounds ---
  05ccc:  .word 0x40003000  ; peripheral
```
