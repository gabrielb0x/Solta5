# func_0x022e0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800022e0) | `0x000022e0` |
| code size | 16 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20001621 — RAM (r2)

## Calls (callees)

- `func_0x01c60` (0x00001c60, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  022e0:  push {r4, lr}                     
  022e2:  movs r3, #2                       
  022e4:  ldr r2, [pc, #8]                  -> RAM
  022e6:  movs r1, #0x32                    
  022e8:  movs r0, #8                       
  022ea:  bl #0x1c60                        -> func_0x01c60
  022ee:  pop {r4, pc}                      
  ; --- literal pool @0x022f0 (1 words) - OUTSIDE function bounds ---
  022f0:  .word 0x20001621  ; RAM
```
