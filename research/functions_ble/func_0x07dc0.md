# func_0x07dc0

| | |
|---|---|
| offset in file | `0x07dc0` |
| vaddr (base 0x01800000) | `0x01807dc0` |
 | code size | 42 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00201bcc — RAM (r0)
- 0x00201bd0 — RAM (r0)

## Calls (callees)

- 0x01618e66 (bl, outside function list)
- 0x01807868 (b, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01807dc0:  push {r4, lr}                     
  01807dc2:  mov r4, r0                        
  01807dc4:  bl #0x1618e66                     
  01807dc8:  cmp r4, #1                        
  01807dca:  bne #0x1807de8                    
  01807dcc:  ldr r0, [pc, #0x344]              (RAM)
  01807dce:  ldrsb.w r0, [r0]                  
  01807dd2:  cmp r0, #0                        
  01807dd4:  ble #0x1807de8                    
  01807dd6:  ldr r0, [pc, #0x340]              (RAM)
  01807dd8:  ldrh r0, [r0]                     
  01807dda:  pop.w {r4, lr}                    
  01807dde:  orr r1, r0, #0x100                
  01807de2:  movs r0, #0xda                    
  01807de4:  b.w #0x16158ce                    
  01807de8:  b #0x1807868                      -> 0x07868 (outside function list)
  ; --- literal pool @0x08114 (2 words) - OUTSIDE function bounds ---
  08114:  .word 0x00201bcc  ; RAM
  08118:  .word 0x00201bd0  ; RAM
```
