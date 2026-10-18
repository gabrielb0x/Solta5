# func_0x096ba

| | |
|---|---|
| offset in file | `0x096ba` |
| vaddr (base 0x01800000) | `0x018096ba` |
 | code size | 58 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00200164 — RAM (r1)
- 0x40080000 - peripheral (r2)
- 0x4300242c - peripheral (r1)

## Calls (callees)

- 0x0161484c (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  018096ba:  push {r4, r5, r6, lr}             
  018096bc:  mov r5, r1                        
  018096be:  ldr r1, [pc, #0x170]              (RAM)
  018096c0:  orr r4, r0, #0x1000000            
  018096c4:  ldrb.w r1, [r1, #0x1e8]           
  018096c8:  and r1, r1, #3                    
  018096cc:  cmp r1, #2                        
  018096ce:  beq #0x18096d4                    
  018096d0:  str r5, [r4]                      
  018096d2:  pop {r4, r5, r6, pc}              
  018096d4:  bl #0x161484c                     
  018096d8:  ldr r2, [pc, #0x138]              (peripheral)
  018096da:  movs r1, #0                       
  018096dc:  str r1, [r2, #8]                  
  018096de:  mov r3, r1                        
  018096e0:  ldr r1, [pc, #0x158]              (peripheral)
  018096e2:  str r3, [r1]                      
  018096e4:  movs r3, #1                       
  018096e6:  str r5, [r4]                      
  018096e8:  str r3, [r1]                      
  018096ea:  str r3, [r2, #8]                  
  018096ec:  pop.w {r4, r5, r6, lr}            
  018096f0:  b.w #0x1614866                    
  ; --- literal pool @0x09814 (1 words) - OUTSIDE function bounds ---
  09814:  .word 0x40080000  ; peripheral
  ; --- literal pool @0x09830 (1 words) - OUTSIDE function bounds ---
  09830:  .word 0x00200164  ; RAM
  ; --- literal pool @0x0983c (1 words) - OUTSIDE function bounds ---
  0983c:  .word 0x4300242c  ; peripheral
```
