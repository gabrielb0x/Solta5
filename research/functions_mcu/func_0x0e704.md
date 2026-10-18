# func_0x0e704

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000e704) | `0x0000e704` |
| code size | 54 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x200012ba — RAM (r1)

## Calls (callees)

- 0x0e72c (b, outside function list)
- 0x1654c (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x07a30` (bl @0x00007b96)
- `func_0x07a30` (bl @0x00007be6)
- `func_0x07a30` (bl @0x00007c34)
- `func_0x07a30` (bl @0x00007c7c)
- `func_0x07a30` (bl @0x00007ccc)
- `func_0x07a30` (bl @0x00007d1a)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x0e71e..0x0e726` (8 B); targets from: 0x0e716
- `0x0e726..0x0e72c` (6 B); targets from: 0x0e70c
- `0x0e72c..0x0e738` (12 B); targets from: 0x0e71c, 0x0e724
- `0x0e738..0x0e73a` (2 B); targets from: 0x0e72e

## Disassembly

```asm
  0e704:  push {r4, lr}                     
  0e706:  bl #0x1654c                       -> 0x1654c (outside function list)
  0e70a:  cmp r0, #0                        
  0e70c:  bge #0xe726                       
  0e70e:  bl #0x1654c                       -> 0x1654c (outside function list)
  0e712:  cmp.w r0, #-0x80000000            
  0e716:  bgt #0xe71e                       
  0e718:  mvn r4, #0x80000000               
  0e71c:  b #0xe72c                         -> 0x0e72c (outside function list)
  0e71e:  bl #0x1654c                       -> 0x1654c (outside function list)
  0e722:  rsbs r4, r0, #0                   
  0e724:  b #0xe72c                         -> 0x0e72c (outside function list)
  0e726:  bl #0x1654c                       -> 0x1654c (outside function list)
  0e72a:  mov r4, r0                        
  0e72c:  cmp r4, #0xc8                     
  0e72e:  ble #0xe738                       
  0e730:  movs r0, #0                       
  0e732:  ldr r1, [pc, #8]                  -> RAM
  0e734:  strb.w r0, [r1, #0x56]            
  0e738:  pop {r4, pc}                      
  ; --- literal pool @0x0e73c (1 words) - OUTSIDE function bounds ---
  0e73c:  .word 0x200012ba  ; RAM
```
