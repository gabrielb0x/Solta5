# func_0x060e4

| | |
|---|---|
| offset in file | `0x060e4` |
| vaddr (base 0x01800000) | `0x018060e4` |
 | code size | 44 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00206970 — RAM (r4)
- 0x20201f70 — RAM (r4)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  018060e4:  push {r4, r5, lr}                 
  018060e6:  ldr r4, [pc, #0x20]               (RAM)
  018060e8:  pop {r5}                          
  018060ea:  str r5, [r4]                      
  018060ec:  pop {r5}                          
  018060ee:  str r5, [r4, #4]                  
  018060f0:  pop {r5}                          
  018060f2:  str r5, [r4, #8]                  
  018060f4:  ldr r4, [pc, #0x14]               (RAM)
  018060f6:  ldr r4, [r4, #0x14]               
  018060f8:  cbz r4, #0x18060fc                
  018060fa:  blx r4                            
  018060fc:  ldr r2, [pc, #8]                  (RAM)
  018060fe:  ldr r4, [r2]                      
  01806100:  ldr r5, [r2, #4]                  
  01806102:  ldr r3, [r2, #8]                  
  01806104:  bx r3                             
  01806106:  movs r0, r0                       
  01806108:  subs r0, r6, #5                   
  0180610a:  movs r0, #0x20                    
  0180610c:  ldr r0, [r6, #0x14]               
  0180610e:  movs r0, r4                       
  ; --- literal pool @0x06108 (2 words) ---
  06108:  .word 0x20201f70  ; RAM
  0610c:  .word 0x00206970  ; RAM
```
