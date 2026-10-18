# func_0x020c4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800020c4) | `0x000020c4` |
| code size | 16 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x2000162d — RAM (r2)

## Calls (callees)

- `func_0x01c60` (0x00001c60, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  020c4:  push {r4, lr}                     
  020c6:  movs r3, #2                       
  020c8:  ldr r2, [pc, #8]                  -> RAM
  020ca:  movs r1, #0x38                    
  020cc:  movs r0, #8                       
  020ce:  bl #0x1c60                        -> func_0x01c60
  020d2:  pop {r4, pc}                      
  ; --- literal pool @0x020d4 (1 words) - OUTSIDE function bounds ---
  020d4:  .word 0x2000162d  ; RAM
```
