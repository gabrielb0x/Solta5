# func_0x0228c

| | |
|---|---|
| offset in file | `0x0228c` |
| vaddr (base 0x01800000) | `0x0180228c` |
 | code size | 108 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x21600000 - other (sb)

## Calls (callees)

- 0x018022d0 (b, outside function list)
- 0x018022ec (b, outside function list)
- 0x018022f0 (b, outside function list)
- 0x01802a50 (bl, outside function list)
- 0x01802dde (bl, outside function list)
- 0x01802de8 (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x022f8` (bl @0x01802306)

## Disassembly

```asm
  0180228c:  push.w {r2, r3, r4, r5, r6, r7, r8, sb, sl, lr}
  01802290:  mov r6, r1                        
  01802292:  ldr r5, [sp, #0x28]               
  01802294:  mov.w r1, #0                      
  01802298:  movs r7, r3                       
  0180229a:  mov r8, r2                        
  0180229c:  str r1, [r5]                      
  0180229e:  beq #0x18022ae                    
  018022a0:  bl #0x1802dde                     -> 0x02dde (outside function list)
  018022a4:  ldr.w sb, [pc, #0x24c]            
  018022a8:  mov r4, r0                        
  018022aa:  cbz r6, #0x18022b2                
  018022ac:  b #0x18022d0                      -> 0x022d0 (outside function list)
  018022ae:  movs r0, #0x2f                    
  018022b0:  b #0x18022ec                      -> 0x022ec (outside function list)
  018022b2:  bl #0x1802de8                     -> 0x02de8 (outside function list)
  018022b6:  ldr r1, [r7, #8]                  
  018022b8:  adds r3, r0, r1                   
  018022ba:  cmp r3, r4                        
  018022bc:  bls #0x18022d0                    
  018022be:  movs r2, #2                       
  018022c0:  movw r1, #0x138a                  
  018022c4:  mov r0, sb                        
  018022c6:  str r4, [sp]                      
  018022c8:  bl #0x1802a50                     -> 0x02a50 (outside function list)
  018022cc:  movs r0, #0x49                    
  018022ce:  b #0x18022ec                      -> 0x022ec (outside function list)
  018022d0:  add.w r0, r6, r8                  
  018022d4:  cmp r0, r4                        
  018022d6:  bls #0x18022f4                    
  018022d8:  strd r8, r4, [sp]                 
  018022dc:  mov r3, r6                        
  018022de:  movs r2, #3                       
  018022e0:  movw r1, #0x138b                  
  018022e4:  mov r0, sb                        
  018022e6:  bl #0x1802a50                     -> 0x02a50 (outside function list)
  018022ea:  movs r0, #0x52                    
  018022ec:  str r0, [r5]                      
  018022ee:  movs r0, #0                       
  018022f0:  pop.w {r2, r3, r4, r5, r6, r7, r8, sb, sl, pc}
  018022f4:  movs r0, #1                       
  018022f6:  b #0x18022f0                      -> 0x022f0 (outside function list)
  ; --- literal pool @0x024f4 (1 words) - OUTSIDE function bounds ---
  024f4:  .word 0x21600000
```
