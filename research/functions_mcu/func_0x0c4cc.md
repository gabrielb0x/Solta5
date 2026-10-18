# func_0x0c4cc

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c4cc) | `0x0000c4cc` |
| code size | 70 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40021000 - peripheral (r1)

## Calls (callees)

- 0x0c4fe (b, outside function list)
- 0x0c50e (b, outside function list)

## Callers (callers / xrefs)

- `func_0x10ba0` (bl @0x00010bb0)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x0c4f0..0x0c4fe` (14 B); targets from: 0x0c4e6
- `0x0c4fe..0x0c50c` (14 B); targets from: 0x0c4ee
- `0x0c50c..0x0c50e` (2 B); targets from: 0x0c4ec
- `0x0c50e..0x0c512` (4 B); targets from: 0x0c4fc, 0x0c50a

## Disassembly

```asm
  0c4cc:  ldr r1, [pc, #0x44]               -> peripheral
  0c4ce:  ldr r1, [r1]                      
  0c4d0:  bic r1, r1, #0x10000              
  0c4d4:  ldr r2, [pc, #0x3c]               -> peripheral
  0c4d6:  str r1, [r2]                      
  0c4d8:  mov r1, r2                        
  0c4da:  ldr r1, [r1]                      
  0c4dc:  bic r1, r1, #0x40000              
  0c4e0:  str r1, [r2]                      
  0c4e2:  cmp.w r0, #0x10000                
  0c4e6:  beq #0xc4f0                       
  0c4e8:  cmp.w r0, #0x40000                
  0c4ec:  bne #0xc50c                       
  0c4ee:  b #0xc4fe                         -> 0x0c4fe (outside function list)
  0c4f0:  ldr r1, [pc, #0x20]               -> peripheral
  0c4f2:  ldr r1, [r1]                      
  0c4f4:  orr r1, r1, #0x10000              
  0c4f8:  ldr r2, [pc, #0x18]               -> peripheral
  0c4fa:  str r1, [r2]                      
  0c4fc:  b #0xc50e                         -> 0x0c50e (outside function list)
  0c4fe:  ldr r1, [pc, #0x14]               -> peripheral
  0c500:  ldr r1, [r1]                      
  0c502:  orr r1, r1, #0x50000              
  0c506:  ldr r2, [pc, #0xc]                -> peripheral
  0c508:  str r1, [r2]                      
  0c50a:  b #0xc50e                         -> 0x0c50e (outside function list)
  0c50c:  nop                               
  0c50e:  nop                               
  0c510:  bx lr                             
  ; --- literal pool @0x0c514 (1 words) - OUTSIDE function bounds ---
  0c514:  .word 0x40021000  ; peripheral
```
