# func_0x0583c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000583c) | `0x0000583c` |
| code size | 52 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x2000092c — RAM (r4)

## Calls (callees)

- 0x05868 (b, outside function list)
- 0x0586c (b, outside function list)

## Callers (callers / xrefs)

- `func_0x053fc` (bl @0x0000540a)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x05864..0x05868` (4 B); targets from: 0x05856
- `0x05868..0x0586c` (4 B); targets from: 0x0584a
- `0x0586c..0x05870` (4 B); targets from: 0x05862

## Disassembly

```asm
  0583c:  push {r4, lr}                     
  0583e:  mov r3, r0                        
  05840:  mov r2, r1                        
  05842:  movs r0, #0                       
  05844:  movs r4, #0                       
  05846:  strb r4, [r2]                     
  05848:  movs r1, #0                       
  0584a:  b #0x5868                         -> 0x05868 (outside function list)
  0584c:  ldr r4, [pc, #0x20]               -> RAM
  0584e:  add.w r4, r4, r1, lsl #3          
  05852:  ldrb r4, [r4, #4]                 
  05854:  cmp r4, r3                        
  05856:  bne #0x5864                       
  05858:  movs r4, #1                       
  0585a:  strb r4, [r2]                     
  0585c:  ldr r4, [pc, #0x10]               -> RAM
  0585e:  add.w r0, r4, r1, lsl #3          
  05862:  b #0x586c                         -> 0x0586c (outside function list)
  05864:  adds r4, r1, #1                   
  05866:  uxth r1, r4                       
  05868:  cmp r1, #0x11                     
  0586a:  blo #0x584c                       
  0586c:  nop                               
  0586e:  pop {r4, pc}                      
  ; --- literal pool @0x05870 (1 words) - OUTSIDE function bounds ---
  05870:  .word 0x2000092c  ; RAM
```
