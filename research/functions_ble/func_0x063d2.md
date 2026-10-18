# func_0x063d2

| | |
|---|---|
| offset in file | `0x063d2` |
| vaddr (base 0x01800000) | `0x018063d2` |
 | code size | 136 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x002004fa — RAM (r1)
- 0x00200cb0 — RAM (r0)
- 0x00206834 — RAM (r5)
- 0x40080000 - peripheral (r7)
- 0x5a5a12a5 - peripheral (r8)

## Calls (callees)

- 0x015f89ac (bl, outside function list)
- 0x015fa7e0 (bl, outside function list)
- 0x0180639a (bl, outside function list)
- 0x0180644e (b, outside function list)
- 0x01806452 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x0645e` (bl @0x01806494)

## Disassembly

```asm
  018063d2:  push.w {r0, r1, r2, r3, r4, r5, r6, r7, r8, sb, sl, lr}
  018063d6:  ldr r0, [pc, #0x154]              (RAM)
  018063d8:  movs r7, #0                       
  018063da:  add r3, sp, #0xc                  
  018063dc:  ldrb r5, [r0, #8]                 
  018063de:  strb.w r7, [sp]                   
  018063e2:  strb.w r7, [sp, #4]               
  018063e6:  strb.w r7, [sp, #8]               
  018063ea:  strb.w r7, [sp, #0xc]             
  018063ee:  add r2, sp, #8                    
  018063f0:  add r1, sp, #4                    
  018063f2:  mov r0, sp                        
  018063f4:  bl #0x15f89ac                     
  018063f8:  ldr r1, [pc, #0x13c]              (RAM)
  018063fa:  subs r5, r5, #1                   
  018063fc:  movw sb, #0x2790                  
  01806400:  ldrb.w r4, [r1, r0, lsl #1]       
  01806404:  movs r0, #0x20                    
  01806406:  lsls r0, r5                       
  01806408:  ldr r5, [pc, #0x138]              (RAM)
  0180640a:  uxtb r6, r0                       
  0180640c:  movs r0, #0xff                    
  0180640e:  strb r7, [r5, #2]                 
  01806410:  strb r0, [r5]                     
  01806412:  strb r0, [r5, #1]                 
  01806414:  strb r0, [r5, #3]                 
  01806416:  ldr r7, [pc, #0x110]              (peripheral)
  01806418:  ldr.w r8, [pc, #0x12c]            (peripheral)
  0180641c:  b #0x1806452                      -> 0x06452 (outside function list)
  0180641e:  movs r0, #0                       
  01806420:  str r0, [r7, #8]                  
  01806422:  mov r0, r4                        
  01806424:  bl #0x180639a                     -> 0x0639a (outside function list)
  01806428:  movs r0, #1                       
  0180642a:  str r0, [r7, #8]                  
  0180642c:  mov r0, sb                        
  0180642e:  bl #0x15fa7e0                     
  01806432:  adds r0, #0x30                    
  01806434:  orr r0, r0, #0x1000000            
  01806438:  ldr r0, [r0]                      
  0180643a:  cmp r0, r8                        
  0180643c:  ldrb r0, [r5]                     
  0180643e:  bne #0x180644a                    
  01806440:  cmp r0, #0xff                     
  01806442:  bne #0x1806446                    
  01806444:  strb r4, [r5, #1]                 
  01806446:  strb r4, [r5]                     
  01806448:  b #0x180644e                      -> 0x0644e (outside function list)
  0180644a:  cmp r0, #0xff                     
  0180644c:  bne #0x1806456                    
  0180644e:  adds r4, r4, #1                   
  01806450:  uxtb r4, r4                       
  01806452:  cmp r4, r6                        
  01806454:  blo #0x180641e                    
  01806456:  pop.w {r0, r1, r2, r3, r4, r5, r6, r7, r8, sb, sl, pc}
  ; --- literal pool @0x06528 (2 words) - OUTSIDE function bounds ---
  06528:  .word 0x40080000  ; peripheral
  0652c:  .word 0x00200cb0  ; RAM
  ; --- literal pool @0x06538 (1 words) - OUTSIDE function bounds ---
  06538:  .word 0x002004fa  ; RAM
  ; --- literal pool @0x06544 (2 words) - OUTSIDE function bounds ---
  06544:  .word 0x00206834  ; RAM
  06548:  .word 0x5a5a12a5  ; peripheral
```
