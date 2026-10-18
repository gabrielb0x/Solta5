# func_0x022a4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800022a4) | `0x000022a4` |
| code size | 16 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x2000161b — RAM (r2)

## Calls (callees)

- `func_0x01c60` (0x00001c60, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  022a4:  push {r4, lr}                     
  022a6:  movs r3, #2                       
  022a8:  ldr r2, [pc, #8]                  -> RAM
  022aa:  movs r1, #0x26                    
  022ac:  movs r0, #8                       
  022ae:  bl #0x1c60                        -> func_0x01c60
  022b2:  pop {r4, pc}                      
  ; --- literal pool @0x022b4 (1 words) - OUTSIDE function bounds ---
  022b4:  .word 0x2000161b  ; RAM
```
