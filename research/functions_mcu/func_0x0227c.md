# func_0x0227c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000227c) | `0x0000227c` |
| code size | 16 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20001617 — RAM (r2)

## Calls (callees)

- `func_0x01c60` (0x00001c60, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0227c:  push {r4, lr}                     
  0227e:  movs r3, #2                       
  02280:  ldr r2, [pc, #8]                  -> RAM
  02282:  movs r1, #0x22                    
  02284:  movs r0, #8                       
  02286:  bl #0x1c60                        -> func_0x01c60
  0228a:  pop {r4, pc}                      
  ; --- literal pool @0x0228c (1 words) - OUTSIDE function bounds ---
  0228c:  .word 0x20001617  ; RAM
```
