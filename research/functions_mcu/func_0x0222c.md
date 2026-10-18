# func_0x0222c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000222c) | `0x0000222c` |
| code size | 16 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x2000160f — RAM (r2)

## Calls (callees)

- `func_0x01c60` (0x00001c60, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0222c:  push {r4, lr}                     
  0222e:  movs r3, #2                       
  02230:  ldr r2, [pc, #8]                  -> RAM
  02232:  movs r1, #0x1a                    
  02234:  movs r0, #8                       
  02236:  bl #0x1c60                        -> func_0x01c60
  0223a:  pop {r4, pc}                      
  ; --- literal pool @0x0223c (1 words) - OUTSIDE function bounds ---
  0223c:  .word 0x2000160f  ; RAM
```
