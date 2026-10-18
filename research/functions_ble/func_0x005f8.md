# func_0x005f8

| | |
|---|---|
| offset in file | `0x005f8` |
| vaddr (base 0x01800000) | `0x018005f8` |
 | code size | 68 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x002007f0 — RAM (r1)
- 0x00202044 — RAM (r0)
- 0x0020672e — RAM (r0)
- 0x40051000 - peripheral (r0)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  018005f8:  push {r4, r5, r6, lr}             
  018005fa:  mov r5, r1                        
  018005fc:  mov r4, r0                        
  018005fe:  cmp r0, #0xa                      
  01800600:  bhi #0x180063a                    
  01800602:  ldr r0, [pc, #0x2c8]              (RAM)
  01800604:  add.w r0, r0, r4, lsl #2          
  01800608:  ldr.w r0, [r0, #0x210]            
  0180060c:  ldr r1, [r0]                      
  0180060e:  lsls r1, r1, #5                   
  01800610:  bmi #0x1800636                    
  01800612:  ldrh r0, [r0, #0x30]              
  01800614:  cbz r0, #0x1800636                
  01800616:  ldr r1, [pc, #0x2c8]              (RAM)
  01800618:  mov r0, r4                        
  0180061a:  ldr r1, [r1]                      
  0180061c:  blx r1                            
  0180061e:  sub.w r0, r4, #8                  
  01800622:  lsls r0, r0, #0x18                
  01800624:  lsrs r1, r0, #0x17                
  01800626:  ldr r0, [pc, #0x2bc]              (peripheral)
  01800628:  add r0, r1                        
  0180062a:  ldrh.w r1, [r0, #0x23e]           
  0180062e:  bic r1, r1, #2                    
  01800632:  strh.w r1, [r0, #0x23e]           
  01800636:  ldr r0, [pc, #0x2b0]              (RAM)
  01800638:  strb r5, [r0, r4]                 
  0180063a:  pop {r4, r5, r6, pc}              
  ; --- literal pool @0x008cc (1 words) - OUTSIDE function bounds ---
  008cc:  .word 0x00202044  ; RAM
  ; --- literal pool @0x008e0 (3 words) - OUTSIDE function bounds ---
  008e0:  .word 0x002007f0  ; RAM
  008e4:  .word 0x40051000  ; peripheral
  008e8:  .word 0x0020672e  ; RAM
```
