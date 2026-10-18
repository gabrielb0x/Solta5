# func_0x02bbc

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080002bbc) | `0x00002bbc` |
| code size | 50 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40010800 - peripheral (r0)
- 0x40010c00 - peripheral (r0)
- 0x40011000 - peripheral (r0)
- 0x40011400 - peripheral (r0)

## Calls (callees)

- 0x02bf2 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x0332c` (bl @0x00003426)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x02bd0..0x02bda` (10 B); targets from: 0x02bca
- `0x02bda..0x02be4` (10 B); targets from: 0x02bd4
- `0x02be4..0x02bee` (10 B); targets from: 0x02bde

## Disassembly

```asm
  02bbc:  push.w {r4, r5, r6, r7, r8, lr}   
  02bc0:  mov r6, r0                        
  02bc2:  mov r8, r1                        
  02bc4:  mov r4, r2                        
  02bc6:  ldr r0, [pc, #0x13c]              -> peripheral
  02bc8:  cmp r6, r0                        
  02bca:  bne #0x2bd0                       
  02bcc:  movs r7, #0                       
  02bce:  b #0x2bf2                         -> 0x02bf2 (outside function list)
  02bd0:  ldr r0, [pc, #0x134]              -> peripheral
  02bd2:  cmp r6, r0                        
  02bd4:  bne #0x2bda                       
  02bd6:  movs r7, #1                       
  02bd8:  b #0x2bf2                         -> 0x02bf2 (outside function list)
  02bda:  ldr r0, [pc, #0x130]              -> peripheral
  02bdc:  cmp r6, r0                        
  02bde:  bne #0x2be4                       
  02be0:  movs r7, #2                       
  02be2:  b #0x2bf2                         -> 0x02bf2 (outside function list)
  02be4:  ldr r0, [pc, #0x128]              -> peripheral
  02be6:  cmp r6, r0                        
  02be8:  bne #0x2bee                       
  02bea:  movs r7, #3                       
  02bec:  b #0x2bf2                         -> 0x02bf2 (outside function list)
  ; --- literal pool @0x02d04 (4 words) - OUTSIDE function bounds ---
  02d04:  .word 0x40010800  ; peripheral
  02d08:  .word 0x40010c00  ; peripheral
  02d0c:  .word 0x40011000  ; peripheral
  02d10:  .word 0x40011400  ; peripheral
```
