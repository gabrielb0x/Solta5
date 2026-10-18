# func_0x063a4

| | |
|---|---|
| offset in file | `0x063a4` |
| vaddr (base 0x01800000) | `0x018063a4` |
 | code size | 46 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00200cb0 — RAM (r1)
- 0x00206834 — RAM (r4)
- 0x40080000 - peripheral (r5)

## Calls (callees)

- 0x0180639a (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x06570` (bl @0x018065e4)

## Disassembly

```asm
  018063a4:  push {r4, r5, lr}                 
  018063a6:  ldr r5, [pc, #0x180]              (peripheral)
  018063a8:  movs r0, #0                       
  018063aa:  str r0, [r5, #8]                  
  018063ac:  ldr r4, [pc, #0x194]              (RAM)
  018063ae:  ldrb r0, [r4]                     
  018063b0:  bl #0x180639a                     -> 0x0639a (outside function list)
  018063b4:  movs r0, #1                       
  018063b6:  str r0, [r5, #8]                  
  018063b8:  ldr r1, [pc, #0x170]              (RAM)
  018063ba:  ldrb r0, [r4]                     
  018063bc:  strb r0, [r1, #0xc]               
  018063be:  lsls r0, r5, #0xb                 
  018063c0:  ldr.w r1, [r0, #0x300]            
  018063c4:  ldrb r2, [r4, #2]                 
  018063c6:  bic r1, r1, #0xff                 
  018063ca:  orrs r1, r2                       
  018063cc:  str.w r1, [r0, #0x300]            
  018063d0:  pop {r4, r5, pc}                  
  ; --- literal pool @0x06528 (2 words) - OUTSIDE function bounds ---
  06528:  .word 0x40080000  ; peripheral
  0652c:  .word 0x00200cb0  ; RAM
  ; --- literal pool @0x06544 (1 words) - OUTSIDE function bounds ---
  06544:  .word 0x00206834  ; RAM
```
