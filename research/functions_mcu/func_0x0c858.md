# func_0x0c858

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c858) | `0x0000c858` |
| code size | 52 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40021000 - peripheral (r4)

## Calls (callees)

- 0x0c87c (b, outside function list)
- 0x0c88e (b, outside function list)

## Callers (callers / xrefs)

- `func_0x0310c` (bl @0x00003134)
- `func_0x0c8a4` (bl @0x0000c8b2)
- `func_0x0c8a4` (bl @0x0000c8cc)
- `func_0x0c8dc` (bl @0x0000c8ea)
- `func_0x0c8dc` (bl @0x0000c904)
- `func_0x0c914` (bl @0x0000c922)
- `func_0x0c914` (bl @0x0000c93c)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x0c86e..0x0c878` (10 B); targets from: 0x0c866
- `0x0c878..0x0c87c` (4 B); targets from: 0x0c870
- `0x0c87c..0x0c88c` (16 B); targets from: 0x0c86c, 0x0c876

## Disassembly

```asm
  0c858:  push {r4, lr}                     
  0c85a:  mov r1, r0                        
  0c85c:  movs r2, #0                       
  0c85e:  movs r3, #0                       
  0c860:  movs r0, #0                       
  0c862:  asrs r2, r1, #5                   
  0c864:  cmp r2, #1                        
  0c866:  bne #0xc86e                       
  0c868:  ldr r4, [pc, #0x24]               -> peripheral
  0c86a:  ldr r3, [r4]                      
  0c86c:  b #0xc87c                         -> 0x0c87c (outside function list)
  0c86e:  cmp r2, #2                        
  0c870:  bne #0xc878                       
  0c872:  ldr r4, [pc, #0x1c]               -> peripheral
  0c874:  ldr r3, [r4, #0x20]               
  0c876:  b #0xc87c                         -> 0x0c87c (outside function list)
  0c878:  ldr r4, [pc, #0x14]               -> peripheral
  0c87a:  ldr r3, [r4, #0x24]               
  0c87c:  and r2, r1, #0x1f                 
  0c880:  movs r4, #1                       
  0c882:  lsls r4, r2                       
  0c884:  ands r4, r3                       
  0c886:  cbz r4, #0xc88c                   
  0c888:  movs r0, #1                       
  0c88a:  b #0xc88e                         -> 0x0c88e (outside function list)
  ; --- literal pool @0x0c890 (1 words) - OUTSIDE function bounds ---
  0c890:  .word 0x40021000  ; peripheral
```
