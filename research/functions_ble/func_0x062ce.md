# func_0x062ce

| | |
|---|---|
| offset in file | `0x062ce` |
| vaddr (base 0x01800000) | `0x018062ce` |
 | code size | 194 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00200164 — RAM (r0)
- 0x00200436 — RAM (r1)
- 0x00200cb0 — RAM (r0)

## Calls (callees)

- 0x015f71f0 (bl, outside function list)
- 0x015f721a (bl, outside function list)
- 0x015f7280 (bl, outside function list)
- 0x015f9f36 (bl, outside function list)
- 0x015fa47c (bl, outside function list)
- `func_0x061a2` (0x018061a2, bl)
- `func_0x061c8` (0x018061c8, bl)
- 0x01806238 (bl, outside function list)
- 0x01806254 (bl, outside function list)
- 0x01806270 (bl, outside function list)
- 0x018062b2 (bl, outside function list)
- 0x01806380 (b, outside function list)
- 0x01806386 (b, outside function list)
- 0x0180638c (b, outside function list)
- `func_0x06748` (0x01806748, bl)

## Callers (callers / xrefs)

- `func_0x065f6` (bl @0x01806604)

## Disassembly

```asm
  018062ce:  push {r4, r5, r6, lr}             
  018062d0:  ldr r0, [pc, #0x258]              (RAM)
  018062d2:  movs r5, #1                       
  018062d4:  ldr r1, [r0]                      
  018062d6:  ubfx r4, r1, #0x10, #8            
  018062da:  uxth r6, r1                       
  018062dc:  bl #0x15f9f36                     
  018062e0:  cbz r0, #0x180630e                
  018062e2:  ldr r0, [pc, #0x250]              (RAM)
  018062e4:  ldrb.w r1, [r0, #0x2df]           
  018062e8:  cmp r1, r4                        
  018062ea:  bne #0x1806314                    
  018062ec:  ldrh.w r1, [r0, #0x2e0]           
  018062f0:  cmp r1, r4                        
  018062f2:  bne #0x1806314                    
  018062f4:  ldrb.w r1, [r0, #0x2d2]           
  018062f8:  cbz r1, #0x1806314                
  018062fa:  ldrb.w r0, [r0, #0x2d5]           
  018062fe:  cbz r0, #0x1806314                
  01806300:  ldr r0, [pc, #0x228]              (RAM)
  01806302:  movs r2, #0xc                     
  01806304:  ldr r1, [pc, #0x234]              (RAM)
  01806306:  adds r0, #0x20                    
  01806308:  bl #0x1806748                     -> func_0x06748
  0180630c:  b #0x1806386                      -> 0x06386 (outside function list)
  0180630e:  mov.w r0, #-1                     
  01806312:  pop {r4, r5, r6, pc}              
  01806314:  cmp r4, #0x85                     
  01806316:  beq #0x1806370                    
  01806318:  bgt #0x180632c                    
  0180631a:  cmp r4, #0xb                      
  0180631c:  beq #0x1806368                    
  0180631e:  cmp r4, #0x1c                     
  01806320:  beq #0x1806358                    
  01806322:  cmp r4, #0x20                     
  01806324:  beq #0x1806378                    
  01806326:  cmp r4, #0x5e                     
  01806328:  bne #0x180633c                    
  0180632a:  b #0x1806380                      -> 0x06380 (outside function list)
  0180632c:  cmp r4, #0xa1                     
  0180632e:  beq #0x1806360                    
  01806330:  cmp r4, #0xc2                     
  01806332:  beq #0x1806340                    
  01806334:  cmp r4, #0xc8                     
  01806336:  beq #0x1806348                    
  01806338:  cmp r4, #0xef                     
  0180633a:  beq #0x1806350                    
  0180633c:  movs r5, #0                       
  0180633e:  b #0x180638c                      -> 0x0638c (outside function list)
  01806340:  mov r0, r6                        
  01806342:  bl #0x18061a2                     -> func_0x061a2
  01806346:  b #0x1806386                      -> 0x06386 (outside function list)
  01806348:  mov r0, r6                        
  0180634a:  bl #0x18061c8                     -> func_0x061c8
  0180634e:  b #0x1806386                      -> 0x06386 (outside function list)
  01806350:  mov r0, r6                        
  01806352:  bl #0x15f71f0                     
  01806356:  b #0x1806386                      -> 0x06386 (outside function list)
  01806358:  mov r0, r6                        
  0180635a:  bl #0x15f721a                     
  0180635e:  b #0x1806386                      -> 0x06386 (outside function list)
  01806360:  mov r0, r6                        
  01806362:  bl #0x15f7280                     
  01806366:  b #0x1806386                      -> 0x06386 (outside function list)
  01806368:  mov r0, r6                        
  0180636a:  bl #0x1806270                     -> 0x06270 (outside function list)
  0180636e:  b #0x1806386                      -> 0x06386 (outside function list)
  01806370:  mov r0, r6                        
  01806372:  bl #0x1806254                     -> 0x06254 (outside function list)
  01806376:  b #0x1806386                      -> 0x06386 (outside function list)
  01806378:  mov r0, r6                        
  0180637a:  bl #0x1806238                     -> 0x06238 (outside function list)
  0180637e:  b #0x1806386                      -> 0x06386 (outside function list)
  01806380:  mov r0, r6                        
  01806382:  bl #0x18062b2                     -> 0x062b2 (outside function list)
  01806386:  movs r0, #2                       
  01806388:  bl #0x15fa47c                     
  0180638c:  mov r0, r5                        
  0180638e:  pop {r4, r5, r6, pc}              
  ; --- literal pool @0x0652c (1 words) - OUTSIDE function bounds ---
  0652c:  .word 0x00200cb0  ; RAM
  ; --- literal pool @0x06534 (1 words) - OUTSIDE function bounds ---
  06534:  .word 0x00200164  ; RAM
  ; --- literal pool @0x0653c (1 words) - OUTSIDE function bounds ---
  0653c:  .word 0x00200436  ; RAM
```
