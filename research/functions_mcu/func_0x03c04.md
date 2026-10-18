# func_0x03c04

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080003c04) | `0x00003c04` |
| code size | 68 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0xedb88320 - other (r7)

## Calls (callees)

- 0x03c14 (b, outside function list)
- 0x03c30 (b, outside function list)
- 0x03c3a (b, outside function list)
- 0x03c40 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x03940` (bl @0x0000394c)
- `func_0x057a0` (bl @0x000057e4)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x03c14..0x03c30` (28 B); targets from: 0x03c10
- `0x03c30..0x03c3a` (10 B); targets from: 0x03c2c
- `0x03c3a..0x03c40` (6 B); targets from: 0x03c20
- `0x03c40..0x03c48` (8 B); targets from: 0x03c18

## Disassembly

```asm
  03c04:  push {r4, r5, r6, r7, lr}         
  03c06:  mov r3, r0                        
  03c08:  mov r4, r1                        
  03c0a:  cbnz r2, #0x3c12                  
  03c0c:  mov.w r0, #-1                     
  03c10:  b #0x3c14                         -> 0x03c14 (outside function list)
  03c12:  mvns r0, r2                       
  03c14:  mov r1, r0                        
  03c16:  movs r0, #0                       
  03c18:  b #0x3c40                         -> 0x03c40 (outside function list)
  03c1a:  ldrb r5, [r3, r0]                 
  03c1c:  eors r1, r5                       
  03c1e:  movs r5, #8                       
  03c20:  b #0x3c3a                         -> 0x03c3a (outside function list)
  03c22:  and r6, r1, #1                    
  03c26:  cbz r6, #0x3c2e                   
  03c28:  mov.w r6, #-1                     
  03c2c:  b #0x3c30                         -> 0x03c30 (outside function list)
  03c2e:  movs r6, #0                       
  03c30:  ldr r7, [pc, #0x14]               
  03c32:  ands r6, r7                       
  03c34:  eor.w r1, r6, r1, lsr #1          
  03c38:  subs r5, r5, #1                   
  03c3a:  cmp r5, #0                        
  03c3c:  bne #0x3c22                       
  03c3e:  adds r0, r0, #1                   
  03c40:  cmp r0, r4                        
  03c42:  blo #0x3c1a                       
  03c44:  mvns r0, r1                       
  03c46:  pop {r4, r5, r6, r7, pc}          
  ; --- literal pool @0x03c48 (1 words) - OUTSIDE function bounds ---
  03c48:  .word 0xedb88320
```
