# func_0x021f0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800021f0) | `0x000021f0` |
| code size | 16 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20001609 — RAM (r2)

## Calls (callees)

- `func_0x01c60` (0x00001c60, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  021f0:  push {r4, lr}                     
  021f2:  movs r3, #2                       
  021f4:  ldr r2, [pc, #8]                  -> RAM
  021f6:  movs r1, #0x14                    
  021f8:  movs r0, #8                       
  021fa:  bl #0x1c60                        -> func_0x01c60
  021fe:  pop {r4, pc}                      
  ; --- literal pool @0x02200 (1 words) - OUTSIDE function bounds ---
  02200:  .word 0x20001609  ; RAM
```
