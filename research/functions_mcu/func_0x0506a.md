# func_0x0506a

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000506a) | `0x0000506a` |
| code size | 70 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x050a2 (b, outside function list)
- 0x050aa (b, outside function list)

## Callers (callers / xrefs)

- `func_0x0170c` (bl @0x00001738)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x0509e..0x050a2` (4 B); targets from: 0x0508a
- `0x050a2..0x050aa` (8 B); targets from: 0x0507c
- `0x050aa..0x050b0` (6 B); targets from: 0x05074

## Disassembly

```asm
  0506a:  push {r4, r5, r6, lr}             
  0506c:  mov r2, r0                        
  0506e:  movs r3, #0                       
  05070:  movs r0, #0                       
  05072:  nop                               
  05074:  b #0x50aa                         -> 0x050aa (outside function list)
  05076:  subs r5, r1, r3                   
  05078:  subs r5, r5, #1                   
  0507a:  sxtb r0, r5                       
  0507c:  b #0x50a2                         -> 0x050a2 (outside function list)
  0507e:  ldrh.w r6, [r2, r0, lsl #1]       
  05082:  adds r5, r0, #1                   
  05084:  ldrh.w r5, [r2, r5, lsl #1]       
  05088:  cmp r6, r5                        
  0508a:  ble #0x509e                       
  0508c:  adds r5, r0, #1                   
  0508e:  ldrh.w r4, [r2, r5, lsl #1]       
  05092:  ldrh.w r6, [r2, r0, lsl #1]       
  05096:  strh.w r6, [r2, r5, lsl #1]       
  0509a:  strh.w r4, [r2, r0, lsl #1]       
  0509e:  subs r5, r0, #1                   
  050a0:  sxtb r0, r5                       
  050a2:  cmp r0, #0                        
  050a4:  bge #0x507e                       
  050a6:  adds r5, r3, #1                   
  050a8:  sxtb r3, r5                       
  050aa:  cmp r3, r1                        
  050ac:  blt #0x5076                       
  050ae:  pop {r4, r5, r6, pc}              
```
