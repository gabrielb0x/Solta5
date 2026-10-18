# func_0x084fc

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800084fc) | `0x000084fc` |
| code size | 26 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40010800 - peripheral (r0)

## Calls (callees)

- 0x087da (bl, outside function list)
- `func_0x087de` (0x000087de, bl)
- `func_0x10870` (0x00010870, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  084fc:  push {r4, lr}                     
  084fe:  movs r1, #0x10                    
  08500:  ldr r0, [pc, #0x14]               -> peripheral
  08502:  bl #0x87da                        -> 0x087da (outside function list)
  08506:  movs r0, #6                       
  08508:  bl #0x10870                       -> func_0x10870
  0850c:  movs r1, #0x10                    
  0850e:  ldr r0, [pc, #8]                  -> peripheral
  08510:  bl #0x87de                        -> func_0x087de
  08514:  pop {r4, pc}                      
  ; --- literal pool @0x08518 (1 words) - OUTSIDE function bounds ---
  08518:  .word 0x40010800  ; peripheral
```
