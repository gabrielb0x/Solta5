# func_0x0093a

| | |
|---|---|
| offset in file | `0x0093a` |
| vaddr (base 0x01800000) | `0x0180093a` |
 | code size | 60 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00202ab0 — RAM (r0)

## Calls (callees)

- 0x0180095c (b, outside function list)
- 0x01802ac8 (bl, outside function list)
- 0x01802ad2 (bl, outside function list)
- 0x01802adc (bl, outside function list)
- 0x01802ae6 (bl, outside function list)
- 0x01802af0 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  0180093a:  push {r3, r4, r5, lr}             
  0180093c:  mov r5, r0                        
  0180093e:  movs r4, #0                       
  01800940:  movs r0, #2                       
  01800942:  bl #0x1802ac8                     -> 0x02ac8 (outside function list)
  01800946:  cbz r0, #0x1800950                
  01800948:  ldr r0, [pc, #0x3dc]              (RAM)
  0180094a:  ldrb r0, [r0]                     
  0180094c:  lsls r0, r0, #0x1f                
  0180094e:  beq #0x1800954                    
  01800950:  movs r4, #0xc                     
  01800952:  b #0x180095c                      -> 0x0095c (outside function list)
  01800954:  bl #0x1802af0                     -> 0x02af0 (outside function list)
  01800958:  bl #0x1802ad2                     -> 0x02ad2 (outside function list)
  0180095c:  ldrh r0, [r5]                     
  0180095e:  mov r1, sp                        
  01800960:  bl #0x1802adc                     -> 0x02adc (outside function list)
  01800964:  strb.w r4, [sp, #3]               
  01800968:  movs r2, #4                       
  0180096a:  mov r1, sp                        
  0180096c:  movs r0, #0xe                     
  0180096e:  bl #0x1802ae6                     -> 0x02ae6 (outside function list)
  01800972:  mov r0, r4                        
  01800974:  pop {r3, r4, r5, pc}              
  ; --- literal pool @0x00d28 (1 words) - OUTSIDE function bounds ---
  00d28:  .word 0x00202ab0  ; RAM
```
