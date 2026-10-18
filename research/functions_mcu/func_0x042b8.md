# func_0x042b8

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800042b8) | `0x000042b8` |
| code size | 118 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x2000008a — RAM (r1)
- 0x20000102 — RAM (r0)
- 0x20000116 — RAM (r0)
- 0x20000118 — RAM (r0)
- 0x40010c00 - peripheral (r0)

## Calls (callees)

- 0x042d2 (b, outside function list)
- 0x04300 (b, outside function list)
- 0x0432c (b, outside function list)
- `func_0x087c8` (0x000087c8, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x042d2..0x042fa` (40 B); targets from: 0x042ce
- `0x042fa..0x04300` (6 B); targets from: 0x042d4
- `0x04300..0x04322` (34 B); targets from: 0x042e6, 0x042f8
- `0x04322..0x0432c` (10 B); targets from: 0x042c0
- `0x0432c..0x0432e` (2 B); targets from: 0x04312, 0x04320

## Disassembly

```asm
  042b8:  push {r4, lr}                     
  042ba:  ldr r0, [pc, #0x74]               -> RAM
  042bc:  ldrb r0, [r0]                     
  042be:  cmp r0, #1                        
  042c0:  bne #0x4322                       
  042c2:  lsls r1, r0, #0xb                 
  042c4:  ldr r0, [pc, #0x6c]               -> peripheral
  042c6:  bl #0x87c8                        -> func_0x087c8
  042ca:  cbz r0, #0x42d0                   
  042cc:  movs r0, #1                       
  042ce:  b #0x42d2                         -> 0x042d2 (outside function list)
  042d0:  movs r0, #0                       
  042d2:  cmp r0, #1                        
  042d4:  bne #0x42fa                       
  042d6:  ldr r0, [pc, #0x60]               -> RAM
  042d8:  ldrb r0, [r0]                     
  042da:  adds r0, r0, #1                   
  042dc:  ldr r1, [pc, #0x58]               -> RAM
  042de:  strb r0, [r1]                     
  042e0:  mov r0, r1                        
  042e2:  ldrb r0, [r0]                     
  042e4:  cmp r0, #5                        
  042e6:  ble #0x4300                       
  042e8:  movs r0, #0                       
  042ea:  strb r0, [r1]                     
  042ec:  movs r0, #1                       
  042ee:  ldr r1, [pc, #0x4c]               -> RAM
  042f0:  strb r0, [r1]                     
  042f2:  movs r0, #0                       
  042f4:  ldr r1, [pc, #0x38]               -> RAM
  042f6:  strb r0, [r1]                     
  042f8:  b #0x4300                         -> 0x04300 (outside function list)
  042fa:  movs r0, #0                       
  042fc:  ldr r1, [pc, #0x38]               -> RAM
  042fe:  strb r0, [r1]                     
  04300:  ldr r0, [pc, #0x3c]               -> RAM
  04302:  ldrh r0, [r0]                     
  04304:  adds r0, r0, #1                   
  04306:  ldr r1, [pc, #0x38]               -> RAM
  04308:  strh r0, [r1]                     
  0430a:  mov r0, r1                        
  0430c:  ldrh r0, [r0]                     
  0430e:  cmp.w r0, #0x3e8                  
  04312:  ble #0x432c                       
  04314:  movs r0, #0                       
  04316:  strh r0, [r1]                     
  04318:  ldr r1, [pc, #0x20]               -> RAM
  0431a:  strb r0, [r1]                     
  0431c:  ldr r1, [pc, #0x10]               -> RAM
  0431e:  strb r0, [r1]                     
  04320:  b #0x432c                         -> 0x0432c (outside function list)
  04322:  movs r0, #0                       
  04324:  ldr r1, [pc, #0x18]               -> RAM
  04326:  strh r0, [r1]                     
  04328:  ldr r1, [pc, #0xc]                -> RAM
  0432a:  strb r0, [r1]                     
  0432c:  pop {r4, pc}                      
  ; --- literal pool @0x04330 (5 words) - OUTSIDE function bounds ---
  04330:  .word 0x20000102  ; RAM
  04334:  .word 0x40010c00  ; peripheral
  04338:  .word 0x20000118  ; RAM
  0433c:  .word 0x2000008a  ; RAM
  04340:  .word 0x20000116  ; RAM
```
