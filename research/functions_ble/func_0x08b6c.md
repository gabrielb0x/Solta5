# func_0x08b6c

| | |
|---|---|
| offset in file | `0x08b6c` |
| vaddr (base 0x01800000) | `0x01808b6c` |
 | code size | 68 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00202044 — RAM (r4)
- 0x00202ab0 — RAM (r1)

## Calls (callees)

- 0x0161484c (bl, outside function list)
- 0x01614866 (bl, outside function list)
- 0x01629dc8 (bl, outside function list)
- `func_0x08408` (0x01808408, bl)
- 0x01808538 (b, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01808b6c:  push.w {r4, r5, r6, r7, r8, lr}   
  01808b70:  mov r6, r1                        
  01808b72:  mov r7, r0                        
  01808b74:  bl #0x161484c                     
  01808b78:  mov r5, r0                        
  01808b7a:  ldr r4, [pc, #0x2a8]              (RAM)
  01808b7c:  ldr r0, [r4, #0x28]               
  01808b7e:  lsls r1, r0, #0x1f                
  01808b80:  bne #0x1808b9c                    
  01808b82:  ldr r1, [pc, #0x2b0]              (RAM)
  01808b84:  ldrb r1, [r1]                     
  01808b86:  lsls r1, r1, #0x1f                
  01808b88:  bne #0x1808b9c                    
  01808b8a:  orr r0, r0, #1                    
  01808b8e:  str r0, [r4, #0x28]               
  01808b90:  bl #0x1808408                     -> func_0x08408
  01808b94:  ldr r0, [r4, #0x28]               
  01808b96:  bic r0, r0, #1                    
  01808b9a:  str r0, [r4, #0x28]               
  01808b9c:  mov r1, r6                        
  01808b9e:  mov r0, r7                        
  01808ba0:  bl #0x1629dc8                     
  01808ba4:  mov r4, r0                        
  01808ba6:  mov r0, r5                        
  01808ba8:  bl #0x1614866                     
  01808bac:  mov r0, r4                        
  01808bae:  b #0x1808538                      -> 0x08538 (outside function list)
  ; --- literal pool @0x08e24 (1 words) - OUTSIDE function bounds ---
  08e24:  .word 0x00202044  ; RAM
  ; --- literal pool @0x08e34 (1 words) - OUTSIDE function bounds ---
  08e34:  .word 0x00202ab0  ; RAM
```
