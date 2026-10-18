# func_0x022f4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800022f4) | `0x000022f4` |
| code size | 16 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x2000162f — RAM (r2)

## Calls (callees)

- `func_0x01c60` (0x00001c60, bl)

## Callers (callers / xrefs)

- `func_0x110fc` (bl @0x00011238)


## Disassembly

```asm
  022f4:  push {r4, lr}                     
  022f6:  movs r3, #2                       
  022f8:  ldr r2, [pc, #8]                  -> RAM
  022fa:  movs r1, #0x3a                    
  022fc:  movs r0, #8                       
  022fe:  bl #0x1c60                        -> func_0x01c60
  02302:  pop {r4, pc}                      
  ; --- literal pool @0x02304 (1 words) - OUTSIDE function bounds ---
  02304:  .word 0x2000162f  ; RAM
```
