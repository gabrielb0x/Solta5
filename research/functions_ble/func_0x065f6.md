# func_0x065f6

| | |
|---|---|
| offset in file | `0x065f6` |
| vaddr (base 0x01800000) | `0x018065f6` |
 | code size | 192 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x0020034c — RAM (r4)
- 0x002004fa — RAM (r7)
- 0x00200c31 — RAM (r5)
- 0x40080000 - peripheral (r0)
- 0x4300242c - peripheral (r2)

## Calls (callees)

- 0x015f7700 (bl, outside function list)
- 0x015f79ea (bl, outside function list)
- 0x015f9f36 (bl, outside function list)
- `func_0x062ce` (0x018062ce, bl)
- `func_0x06570` (0x01806570, bl)
- 0x0180661a (b, outside function list)
- 0x01806682 (b, outside function list)
- 0x018066b2 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x066b6` (b @0x018066ec)

## Disassembly

```asm
  018065f6:  push.w {r4, r5, r6, r7, r8, sb, sl, lr}
  018065fa:  ldr r4, [pc, #0x18c]              (RAM)
  018065fc:  bl #0x15f9f36                     
  01806600:  ldr r5, [pc, #0x178]              (RAM)
  01806602:  cbz r0, #0x1806612                
  01806604:  bl #0x18062ce                     -> func_0x062ce
  01806608:  mov r6, r0                        
  0180660a:  cmp r0, #1                        
  0180660c:  beq #0x180661e                    
  0180660e:  movs r0, #0x11                    
  01806610:  b #0x1806682                      -> 0x06682 (outside function list)
  01806612:  movs r0, #0x10                    
  01806614:  strb r0, [r5, #1]                 
  01806616:  mov.w r0, #-1                     
  0180661a:  pop.w {r4, r5, r6, r7, r8, sb, sl, pc}
  0180661e:  ldr r7, [pc, #0x16c]              (RAM)
  01806620:  movs r0, #0xc                     
  01806622:  strh r0, [r7, #4]                 
  01806624:  ldrb r0, [r4]                     
  01806626:  and r0, r0, #3                    
  0180662a:  bl #0x15f7700                     
  0180662e:  mov.w r8, #0x12                   
  01806632:  mvn sb, #3                        
  01806636:  cbz r0, #0x1806664                
  01806638:  movs r1, #1                       
  0180663a:  mov r0, r4                        
  0180663c:  bl #0x1806570                     -> func_0x06570
  01806640:  cmp r0, #1                        
  01806642:  beq #0x180666c                    
  01806644:  ldrb r0, [r4]                     
  01806646:  bic r0, r0, #3                    
  0180664a:  strb r0, [r4]                     
  0180664c:  movs r0, #0                       
  0180664e:  bl #0x15f7700                     
  01806652:  cbz r0, #0x1806664                
  01806654:  movs r1, #1                       
  01806656:  mov r0, r4                        
  01806658:  bl #0x1806570                     -> func_0x06570
  0180665c:  cmp r0, #1                        
  0180665e:  beq #0x180666c                    
  01806660:  movs r0, #0                       
  01806662:  b #0x180661a                      -> 0x0661a (outside function list)
  01806664:  strb.w r8, [r5, #1]               
  01806668:  mov r0, sb                        
  0180666a:  b #0x180661a                      -> 0x0661a (outside function list)
  0180666c:  ldrb r0, [r4]                     
  0180666e:  lsls r1, r0, #0x1d                
  01806670:  bpl #0x180668e                    
  01806672:  ubfx r0, r0, #3, #1               
  01806676:  bl #0x15f79ea                     
  0180667a:  mov r6, r0                        
  0180667c:  cmp r0, #1                        
  0180667e:  beq #0x1806686                    
  01806680:  movs r0, #0x13                    
  01806682:  strb r0, [r5, #1]                 
  01806684:  b #0x18066b2                      -> 0x066b2 (outside function list)
  01806686:  ldrb r0, [r4]                     
  01806688:  bic r0, r0, #4                    
  0180668c:  strb r0, [r4]                     
  0180668e:  and r0, r0, #3                    
  01806692:  cmp r0, #2                        
  01806694:  bne #0x18066b2                    
  01806696:  ldr r0, [pc, #0xe8]               (peripheral)
  01806698:  movs r1, #0                       
  0180669a:  str r1, [r0, #8]                  
  0180669c:  ldr r2, [pc, #0xf0]               (peripheral)
  0180669e:  movs r1, #1                       
  018066a0:  str r1, [r2]                      
  018066a2:  ldr.w r2, [r0, #0x11c]            
  018066a6:  subs r2, r2, #4                   
  018066a8:  str.w r2, [r0, #0x11c]            
  018066ac:  movs r2, #8                       
  018066ae:  strh r2, [r7, #4]                 
  018066b0:  str r1, [r0, #8]                  
  018066b2:  mov r0, r6                        
  018066b4:  b #0x180661a                      -> 0x0661a (outside function list)
  ; --- literal pool @0x0677c (2 words) - OUTSIDE function bounds ---
  0677c:  .word 0x00200c31  ; RAM
  06780:  .word 0x40080000  ; peripheral
  ; --- literal pool @0x06788 (3 words) - OUTSIDE function bounds ---
  06788:  .word 0x0020034c  ; RAM
  0678c:  .word 0x002004fa  ; RAM
  06790:  .word 0x4300242c  ; peripheral
```
