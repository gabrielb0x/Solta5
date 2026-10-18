# func_0x04de0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080004de0) | `0x00004de0` |
| code size | 40 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x01bdc` (0x00001bdc, bl)

## Callers (callers / xrefs)

- `func_0x05b8c` (bl @0x00005b90)


## Disassembly

```asm
  04de0:  push {r3, r4, r5, lr}             
  04de2:  movs r4, #0                       
  04de4:  movs r0, #0x93                    
  04de6:  bl #0x1bdc                        -> func_0x01bdc
  04dea:  ands r4, r0                       
  04dec:  movs r0, #0x94                    
  04dee:  bl #0x1bdc                        -> func_0x01bdc
  04df2:  ands r4, r0                       
  04df4:  mov.w r0, #0x1f4                  
  04df8:  str r0, [sp]                      
  04dfa:  nop                               
  04dfc:  ldr r0, [sp]                      
  04dfe:  subs r1, r0, #1                   
  04e00:  str r1, [sp]                      
  04e02:  cmp r0, #0                        
  04e04:  bne #0x4dfc                       
  04e06:  pop {r3, r4, r5, pc}              
```
