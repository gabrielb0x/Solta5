# func_0x0196e

| | |
|---|---|
| offset in file | `0x0196e` |
| vaddr (base 0x01800000) | `0x0180196e` |
 | code size | 34 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00200d30 — RAM (r4)
- 0x21600002 - other (r0)

## Calls (callees)

- 0x01802a50 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  0180196e:  push {r4, lr}                     
  01801970:  ldr r4, [pc, #0x2ac]              (RAM)
  01801972:  ldrh r3, [r4]                     
  01801974:  lsls r0, r3, #0x1f                
  01801976:  beq #0x180198c                    
  01801978:  ldr r0, [pc, #0x28c]              
  0180197a:  movs r2, #1                       
  0180197c:  movw r1, #0x1394                  
  01801980:  subs r0, r0, #2                   
  01801982:  bl #0x1802a50                     -> 0x02a50 (outside function list)
  01801986:  ldrh r0, [r4]                     
  01801988:  adds r0, r0, #1                   
  0180198a:  strh r0, [r4]                     
  0180198c:  movs r0, #0                       
  0180198e:  pop {r4, pc}                      
  ; --- literal pool @0x01c08 (1 words) - OUTSIDE function bounds ---
  01c08:  .word 0x21600002
  ; --- literal pool @0x01c20 (1 words) - OUTSIDE function bounds ---
  01c20:  .word 0x00200d30  ; RAM
```
