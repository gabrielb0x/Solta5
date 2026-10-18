# func_0x058f6

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800058f6) | `0x000058f6` |
| code size | 18 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x05970` (0x00005970, bl)
- 0x0597c (bl, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  058f6:  push {r4, lr}                     
  058f8:  movs r0, #0x10                    
  058fa:  bl #0x597c                        -> 0x0597c (outside function list)
  058fe:  cbz r0, #0x5906                   
  05900:  movs r0, #0x10                    
  05902:  bl #0x5970                        -> func_0x05970
  05906:  pop {r4, pc}                      
```
