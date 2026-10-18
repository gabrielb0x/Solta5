# func_0x074de

| | |
|---|---|
| offset in file | `0x074de` |
| vaddr (base 0x01800000) | `0x018074de` |
 | code size | 64 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x000f4240 - other (r1)
- 0x002000f4 — RAM (r2)
- 0x00201a94 — RAM (r5)
- 0x00206854 — RAM (r1)
- 0x40058000 - peripheral (r6)

## Calls (callees)

- 0x0162e1f2 (bl, outside function list)
- 0x017f4228 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  018074de:  push {r4, r5, r6, lr}             
  018074e0:  ldr r5, [pc, #0x390]              (RAM)
  018074e2:  ldr r6, [pc, #0x394]              (peripheral)
  018074e4:  ldrb r0, [r5, #4]                 
  018074e6:  lsls r0, r0, #0x1a                
  018074e8:  bpl #0x18074f2                    
  018074ea:  ldr.w r0, [r6, #0x17c]            
  018074ee:  bic r4, r0, #0xfc000000           
  018074f2:  bl #0x162e1f2                     
  018074f6:  ldrb r0, [r5, #4]                 
  018074f8:  lsls r0, r0, #0x1a                
  018074fa:  bpl #0x180751c                    
  018074fc:  ldr.w r0, [r6, #0x17c]            
  01807500:  ldr r1, [pc, #0x378]              
  01807502:  subs r0, r0, r4                   
  01807504:  bic r0, r0, #0xfc000000           
  01807508:  umull r0, r1, r0, r1              
  0180750c:  ldr r2, [pc, #0x370]              (RAM)
  0180750e:  movs r3, #0                       
  01807510:  ldr r2, [r2]                      
  01807512:  bl #0x17f4228                     
  01807516:  ldr r1, [pc, #0x36c]              (RAM)
  01807518:  adds r0, r0, #1                   
  0180751a:  str r0, [r1]                      
  0180751c:  pop {r4, r5, r6, pc}              
  ; --- literal pool @0x07874 (5 words) - OUTSIDE function bounds ---
  07874:  .word 0x00201a94  ; RAM
  07878:  .word 0x40058000  ; peripheral
  0787c:  .word 0x000f4240
  07880:  .word 0x002000f4  ; RAM
  07884:  .word 0x00206854  ; RAM
```
