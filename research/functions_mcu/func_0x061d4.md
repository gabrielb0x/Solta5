# func_0x061d4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800061d4) | `0x000061d4` |
| code size | 12 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40022000 - peripheral (r1)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x06230` (bl @0x00006238)


## Disassembly

```asm
  061d4:  ldr r1, [pc, #8]                  -> peripheral
  061d6:  ldr r1, [r1, #0xc]                
  061d8:  orrs r1, r0                       
  061da:  ldr r2, [pc, #4]                  -> peripheral
  061dc:  str r1, [r2, #0xc]                
  061de:  bx lr                             
  ; --- literal pool @0x061e0 (1 words) - OUTSIDE function bounds ---
  061e0:  .word 0x40022000  ; peripheral
```
