# func_0x089c6

| | |
|---|---|
| offset in file | `0x089c6` |
| vaddr (base 0x01800000) | `0x018089c6` |
 | code size | 172 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00202044 — RAM (r1)
- 0x00fa1349 - other (r0)
- 0x40051000 - peripheral (r5)

## Calls (callees)

- 0x015f5fa4 (bl, outside function list)
- 0x0161484c (bl, outside function list)
- 0x01614866 (bl, outside function list)
- 0x018089f4 (b, outside function list)
- 0x01808a24 (b, outside function list)
- 0x01808a46 (b, outside function list)
- 0x01808a68 (b, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  018089c6:  push {r4, r5, r6, lr}             
  018089c8:  ldr r5, [pc, #0x34]               (peripheral)
  018089ca:  mov r4, r0                        
  018089cc:  cmp r0, #1                        
  018089ce:  beq #0x18089d8                    
  018089d0:  cmp r4, #5                        
  018089d2:  beq #0x1808a24                    
  018089d4:  cbz r4, #0x18089f6                
  018089d6:  b #0x1808a68                      -> 0x08a68 (outside function list)
  018089d8:  strh r4, [r5]                     
  018089da:  ldr r0, [pc, #0x38]               
  018089dc:  mov r3, r4                        
  018089de:  movs r2, #1                       
  018089e0:  mov.w r1, #0x1280                 
  018089e4:  adds r0, #0xa6                    
  018089e6:  bl #0x15f5fa4                     
  018089ea:  ldrh.w r0, [r5, #0x170]           
  018089ee:  lsls r0, r0, #0x16                
  018089f0:  bmi #0x1808a20                    
  018089f2:  movs r0, #4                       
  018089f4:  pop {r4, r5, r6, pc}              
  018089f6:  b #0x1808a24                      -> 0x08a24 (outside function list)
  018089f8:  movs r0, #0x44                    
  018089fa:  movs r0, r4                       
  018089fc:  lsrs r0, r5, #0xb                 
  018089fe:  movs r0, r4                       
  01808a00:  asrs r0, r0, #0x20                
  01808a02:  ands r5, r0                       
  01808a04:  .byte 0x00, 0xcf                  
  01808a06:  movs r5, r0                       
  01808a08:  asrs r4, r1, #4                   
  01808a0a:  lsls r2, r7, #3                   
  01808a0c:  subs r4, r2, r2                   
  01808a0e:  movs r0, r4                       
  01808a10:  lsls r0, r1, #0x1f                
  01808a12:  movs r0, r4                       
  01808a14:  asrs r1, r1, #0xd                 
  01808a16:  lsls r2, r7, #3                   
  01808a18:  lsrs r4, r4, #0xb                 
  01808a1a:  movs r0, r4                       
  01808a1c:  adds r4, r4, #3                   
  01808a1e:  movs r0, r4                       
  01808a20:  movs r0, #0                       
  01808a22:  b #0x18089f4                      -> 0x089f4 (outside function list)
  01808a24:  bl #0x161484c                     
  01808a28:  mov r2, r0                        
  01808a2a:  ldrh.w r0, [r5, #0x46]            
  01808a2e:  movs r1, #0                       
  01808a30:  cmp r4, #5                        
  01808a32:  beq #0x1808a38                    
  01808a34:  cbz r4, #0x1808a40                
  01808a36:  b #0x1808a46                      -> 0x08a46 (outside function list)
  01808a38:  ldrh.w r1, [r5, #0x54]            
  01808a3c:  lsrs r1, r1, #0xc                 
  01808a3e:  b #0x1808a46                      -> 0x08a46 (outside function list)
  01808a40:  ldr r1, [pc, #0x3e0]              (RAM)
  01808a42:  ldrb.w r1, [r1, #0x1e2]           
  01808a46:  cmp.w r1, r0, lsr #8              
  01808a4a:  bne #0x1808a52                    
  01808a4c:  uxtb r0, r0                       
  01808a4e:  add.w r0, r0, #0x3f00             
  01808a52:  uxtb r3, r0                       
  01808a54:  cmp r3, r1                        
  01808a56:  bne #0x1808a5e                    
  01808a58:  bic r0, r0, #0xff                 
  01808a5c:  adds r0, #0x3f                    
  01808a5e:  strh.w r0, [r5, #0x46]            
  01808a62:  mov r0, r2                        
  01808a64:  bl #0x1614866                     
  01808a68:  mov r0, r4                        
  01808a6a:  pop.w {r4, r5, r6, lr}            
  01808a6e:  b.w #0x161fe22                    
  ; --- literal pool @0x08a00 (1 words) ---
  08a00:  .word 0x40051000  ; peripheral
  ; --- literal pool @0x08a14 (1 words) ---
  08a14:  .word 0x00fa1349
  ; --- literal pool @0x08e24 (1 words) - OUTSIDE function bounds ---
  08e24:  .word 0x00202044  ; RAM
```
