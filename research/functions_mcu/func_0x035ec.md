# func_0x035ec

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800035ec) | `0x000035ec` |
| code size | 18 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x05cd0` (bl @0x00005d10)


## Disassembly

```asm
  035ec:  mov.w r0, #-0x1fff2000            
  035f0:  ldr r0, [r0, #0x10]               
  035f2:  bic r0, r0, #2                    
  035f6:  mov.w r1, #-0x1fff2000            
  035fa:  str r0, [r1, #0x10]               
  035fc:  bx lr                             
```
