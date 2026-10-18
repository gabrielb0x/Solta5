# func_0x0608c

| | |
|---|---|
| offset in file | `0x0608c` |
| vaddr (base 0x01800000) | `0x0180608c` |
 | code size | 44 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00206970 — RAM (r4)
- 0x20201f50 — RAM (r4)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  0180608c:  push {r4, r5, lr}                 
  0180608e:  ldr r4, [pc, #0x20]               (RAM)
  01806090:  pop {r5}                          
  01806092:  str r5, [r4]                      
  01806094:  pop {r5}                          
  01806096:  str r5, [r4, #4]                  
  01806098:  pop {r5}                          
  0180609a:  str r5, [r4, #8]                  
  0180609c:  ldr r4, [pc, #0x14]               (RAM)
  0180609e:  ldr r4, [r4, #0xc]                
  018060a0:  cbz r4, #0x18060a4                
  018060a2:  blx r4                            
  018060a4:  ldr r2, [pc, #8]                  (RAM)
  018060a6:  ldr r4, [r2]                      
  018060a8:  ldr r5, [r2, #4]                  
  018060aa:  ldr r3, [r2, #8]                  
  018060ac:  bx r3                             
  018060ae:  movs r0, r0                       
  018060b0:  subs r0, r2, #5                   
  018060b2:  movs r0, #0x20                    
  018060b4:  ldr r0, [r6, #0x14]               
  018060b6:  movs r0, r4                       
  ; --- literal pool @0x060b0 (2 words) ---
  060b0:  .word 0x20201f50  ; RAM
  060b4:  .word 0x00206970  ; RAM
```
