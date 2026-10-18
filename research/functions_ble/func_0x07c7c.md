# func_0x07c7c

| | |
|---|---|
| offset in file | `0x07c7c` |
| vaddr (base 0x01800000) | `0x01807c7c` |
 | code size | 42 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x0161fbf4 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01807c7c:  push {r4, r5, r6, lr}             
  01807c7e:  mov r5, r0                        
  01807c80:  cmp r0, #3                        
  01807c82:  blo #0x1807c8a                    
  01807c84:  mov.w r0, #-1                     
  01807c88:  pop {r4, r5, r6, pc}              
  01807c8a:  bl #0x161fbf4                     
  01807c8e:  mov r4, r0                        
  01807c90:  mov r0, r5                        
  01807c92:  bl #0x161fbf4                     
  01807c96:  and r1, r0, #0x30000              
  01807c9a:  and r2, r4, #0x30000              
  01807c9e:  cmp r1, r2                        
  01807ca0:  bne #0x1807c8e                    
  01807ca2:  mov r0, r4                        
  01807ca4:  pop {r4, r5, r6, pc}              
```
