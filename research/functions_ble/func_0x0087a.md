# func_0x0087a

| | |
|---|---|
| offset in file | `0x0087a` |
| vaddr (base 0x01800000) | `0x0180087a` |
 | code size | 80 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00202044 — RAM (r0)

## Calls (callees)

- `func_0x0069e` (0x0180069e, bl)
- 0x018008a4 (b, outside function list)
- 0x01802ac8 (bl, outside function list)
- 0x01802ad2 (bl, outside function list)
- 0x01802adc (bl, outside function list)
- 0x01802ae6 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  0180087a:  push {r1, r2, r3, r4, r5, lr}     
  0180087c:  mov r5, r0                        
  0180087e:  movs r0, #0                       
  01800880:  strb.w r0, [sp, #8]               
  01800884:  movs r0, #2                       
  01800886:  bl #0x1802ac8                     -> 0x02ac8 (outside function list)
  0180088a:  cbz r0, #0x1800896                
  0180088c:  ldr r0, [pc, #0x3c]               (RAM)
  0180088e:  ldrb.w r0, [r0, #0x28]            
  01800892:  lsls r0, r0, #0x1f                
  01800894:  beq #0x180089a                    
  01800896:  movs r4, #0xc                     
  01800898:  b #0x18008a4                      -> 0x008a4 (outside function list)
  0180089a:  add r1, sp, #8                    
  0180089c:  mov r0, r5                        
  0180089e:  bl #0x180069e                     -> func_0x0069e
  018008a2:  mov r4, r0                        
  018008a4:  bl #0x1802ad2                     -> 0x02ad2 (outside function list)
  018008a8:  ldrh r0, [r5]                     
  018008aa:  mov r1, sp                        
  018008ac:  bl #0x1802adc                     -> 0x02adc (outside function list)
  018008b0:  ldrb.w r0, [sp, #8]               
  018008b4:  strb.w r0, [sp, #4]               
  018008b8:  strb.w r4, [sp, #3]               
  018008bc:  movs r2, #5                       
  018008be:  mov r1, sp                        
  018008c0:  movs r0, #0xe                     
  018008c2:  bl #0x1802ae6                     -> 0x02ae6 (outside function list)
  018008c6:  mov r0, r4                        
  018008c8:  pop {r1, r2, r3, r4, r5, pc}      
  ; --- literal pool @0x008cc (1 words) - OUTSIDE function bounds ---
  008cc:  .word 0x00202044  ; RAM
```
