# func_0x087f8

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800087f8) | `0x000087f8` |
| code size | 60 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x08820 (b, outside function list)
- 0x08824 (b, outside function list)
- 0x08828 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x0d878` (bl @0x0000d898)
- `func_0x1330c` (bl @0x00013324)
- `func_0x1330c` (bl @0x00013358)
- `func_0x13b14` (bl @0x00013b46)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x08820..0x08824` (4 B); targets from: 0x0881a
- `0x08824..0x08828` (4 B); targets from: 0x0880a
- `0x08828..0x08834` (12 B); targets from: 0x08800

## Disassembly

```asm
  087f8:  push {r4, r5, lr}                 
  087fa:  mov r2, r0                        
  087fc:  mov r3, r1                        
  087fe:  movs r0, #0                       
  08800:  b #0x8828                         -> 0x08828 (outside function list)
  08802:  ldrb r4, [r2], #1                 
  08806:  eors r0, r4                       
  08808:  movs r1, #8                       
  0880a:  b #0x8824                         -> 0x08824 (outside function list)
  0880c:  and r4, r0, #0x80                 
  08810:  cbz r4, #0x881c                   
  08812:  movs r4, #0x2f                    
  08814:  eor.w r4, r4, r0, lsl #1          
  08818:  uxtb r0, r4                       
  0881a:  b #0x8820                         -> 0x08820 (outside function list)
  0881c:  lsls r4, r0, #0x19                
  0881e:  lsrs r0, r4, #0x18                
  08820:  subs r4, r1, #1                   
  08822:  uxtb r1, r4                       
  08824:  cmp r1, #0                        
  08826:  bgt #0x880c                       
  08828:  subs r4, r3, #0                   
  0882a:  sub.w r5, r3, #1                  
  0882e:  uxtb r3, r5                       
  08830:  bne #0x8802                       
  08832:  pop {r4, r5, pc}                  
```
