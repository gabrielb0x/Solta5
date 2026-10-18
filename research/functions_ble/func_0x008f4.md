# func_0x008f4

| | |
|---|---|
| offset in file | `0x008f4` |
| vaddr (base 0x01800000) | `0x018008f4` |
 | code size | 70 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x0180091c (b, outside function list)
- 0x01802a96 (bl, outside function list)
- 0x01802abe (bl, outside function list)
- 0x01802ac8 (bl, outside function list)
- 0x01802ad2 (bl, outside function list)
- 0x01802adc (bl, outside function list)
- 0x01802ae6 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  018008f4:  push {r3, r4, r5, lr}             
  018008f6:  mov r5, r0                        
  018008f8:  movs r4, #0                       
  018008fa:  movs r0, #2                       
  018008fc:  bl #0x1802ac8                     -> 0x02ac8 (outside function list)
  01800900:  cbz r0, #0x1800910                
  01800902:  ldrb r0, [r5, #3]                 
  01800904:  bl #0x1802a96                     -> 0x02a96 (outside function list)
  01800908:  cbz r0, #0x1800914                
  0180090a:  ldrh r1, [r0, #0x1c]              
  0180090c:  lsls r1, r1, #0x16                
  0180090e:  bpl #0x1800918                    
  01800910:  movs r4, #0xc                     
  01800912:  b #0x180091c                      -> 0x0091c (outside function list)
  01800914:  movs r4, #0x42                    
  01800916:  b #0x180091c                      -> 0x0091c (outside function list)
  01800918:  bl #0x1802abe                     -> 0x02abe (outside function list)
  0180091c:  bl #0x1802ad2                     -> 0x02ad2 (outside function list)
  01800920:  ldrh r0, [r5]                     
  01800922:  mov r1, sp                        
  01800924:  bl #0x1802adc                     -> 0x02adc (outside function list)
  01800928:  strb.w r4, [sp, #3]               
  0180092c:  movs r2, #4                       
  0180092e:  mov r1, sp                        
  01800930:  movs r0, #0xe                     
  01800932:  bl #0x1802ae6                     -> 0x02ae6 (outside function list)
  01800936:  mov r0, r4                        
  01800938:  pop {r3, r4, r5, pc}              
```
