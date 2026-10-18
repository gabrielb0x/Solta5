# func_0x07c64

| | |
|---|---|
| offset in file | `0x07c64` |
| vaddr (base 0x01800000) | `0x01807c64` |
 | code size | 24 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x01807c54 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01807c64:  push {lr}                         
  01807c66:  bl #0x1807c54                     -> 0x07c54 (outside function list)
  01807c6a:  mov r2, r0                        
  01807c6c:  bl #0x1807c54                     -> 0x07c54 (outside function list)
  01807c70:  asrs r1, r0, #0x10                
  01807c72:  cmp.w r1, r2, asr #16             
  01807c76:  bne #0x1807c6a                    
  01807c78:  mov r0, r2                        
  01807c7a:  pop {pc}                          
```
