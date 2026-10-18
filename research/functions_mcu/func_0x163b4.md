# func_0x163b4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800163b4) | `0x000163b4` |
| code size | 76 B |
| region | code G |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40010800 - peripheral (r0)
- 0x40010c00 - peripheral (r0)
- 0x40011000 - peripheral (r0)
- 0x40011400 - peripheral (r0)

## Calls (callees)

- `func_0x0c6a4` (0x0000c6a4, bl)
- 0x163f6 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x0332c` (bl @0x00003348)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x163c8..0x163d8` (16 B); targets from: 0x163bc
- `0x163d8..0x163e8` (16 B); targets from: 0x163cc
- `0x163e8..0x163f6` (14 B); targets from: 0x163dc
- `0x163f6..0x16400` (10 B); targets from: 0x163c6, 0x163d6, 0x163e6, 0x163ec

## Disassembly

```asm
  163b4:  push {r4, lr}                     
  163b6:  mov r4, r0                        
  163b8:  ldr r0, [pc, #0x44]               -> peripheral
  163ba:  cmp r4, r0                        
  163bc:  bne #0x163c8                      
  163be:  movs r1, #1                       
  163c0:  movs r0, #4                       
  163c2:  bl #0xc6a4                        -> func_0x0c6a4
  163c6:  b #0x163f6                        -> 0x163f6 (outside function list)
  163c8:  ldr r0, [pc, #0x38]               -> peripheral
  163ca:  cmp r4, r0                        
  163cc:  bne #0x163d8                      
  163ce:  movs r1, #1                       
  163d0:  movs r0, #8                       
  163d2:  bl #0xc6a4                        -> func_0x0c6a4
  163d6:  b #0x163f6                        -> 0x163f6 (outside function list)
  163d8:  ldr r0, [pc, #0x2c]               -> peripheral
  163da:  cmp r4, r0                        
  163dc:  bne #0x163e8                      
  163de:  movs r1, #1                       
  163e0:  movs r0, #0x10                    
  163e2:  bl #0xc6a4                        -> func_0x0c6a4
  163e6:  b #0x163f6                        -> 0x163f6 (outside function list)
  163e8:  ldr r0, [pc, #0x20]               -> peripheral
  163ea:  cmp r4, r0                        
  163ec:  bne #0x163f6                      
  163ee:  movs r1, #1                       
  163f0:  movs r0, #0x20                    
  163f2:  bl #0xc6a4                        -> func_0x0c6a4
  163f6:  movs r1, #1                       
  163f8:  mov r0, r1                        
  163fa:  bl #0xc6a4                        -> func_0x0c6a4
  163fe:  pop {r4, pc}                      
  ; --- literal pool @0x16400 (4 words) - OUTSIDE function bounds ---
  16400:  .word 0x40010800  ; peripheral
  16404:  .word 0x40010c00  ; peripheral
  16408:  .word 0x40011000  ; peripheral
  1640c:  .word 0x40011400  ; peripheral
```
