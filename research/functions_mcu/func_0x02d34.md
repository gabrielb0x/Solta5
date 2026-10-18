# func_0x02d34

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080002d34) | `0x00002d34` |
| code size | 36 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000b5c — RAM (r0)

## Calls (callees)

- 0x02d56 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x04bc0` (bl @0x00004bdc)
- `func_0x04c84` (bl @0x00004cae)
- `func_0x04cbc` (bl @0x00004d10)
- `func_0x04cbc` (bl @0x00004d1c)
- `func_0x04cbc` (bl @0x00004d2e)


## Disassembly

```asm
  02d34:  ldr r0, [pc, #0x20]               -> RAM
  02d36:  ldrh r0, [r0]                     
  02d38:  cmp r0, #1                        
  02d3a:  beq #0x2d42                       
  02d3c:  ldr r0, [pc, #0x18]               -> RAM
  02d3e:  ldrh r0, [r0]                     
  02d40:  cbnz r0, #0x2d4c                  
  02d42:  cpsie i                           
  02d44:  movs r0, #0                       
  02d46:  ldr r1, [pc, #0x10]               -> RAM
  02d48:  strh r0, [r1]                     
  02d4a:  b #0x2d56                         -> 0x02d56 (outside function list)
  02d4c:  ldr r0, [pc, #8]                  -> RAM
  02d4e:  ldrh r0, [r0]                     
  02d50:  subs r0, r0, #1                   
  02d52:  ldr r1, [pc, #4]                  -> RAM
  02d54:  strh r0, [r1]                     
  02d56:  bx lr                             
  ; --- literal pool @0x02d58 (1 words) - OUTSIDE function bounds ---
  02d58:  .word 0x20000b5c  ; RAM
```
