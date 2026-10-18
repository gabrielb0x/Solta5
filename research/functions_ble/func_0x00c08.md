# func_0x00c08

| | |
|---|---|
| offset in file | `0x00c08` |
| vaddr (base 0x01800000) | `0x01800c08` |
 | code size | 52 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00202044 — RAM (r0)
- 0x00206838 — RAM (r1)

## Calls (callees)

- 0x01802bd6 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01800c08:  push {r4, lr}                     
  01800c0a:  mov r4, r2                        
  01800c0c:  bl #0x1802bd6                     -> 0x02bd6 (outside function list)
  01800c10:  ldr r1, [pc, #0x148]              (RAM)
  01800c12:  ldr r0, [pc, #0x118]              (RAM)
  01800c14:  ldrb r1, [r1, #5]                 
  01800c16:  strb.w r1, [r0, #0x29c]           
  01800c1a:  mov r3, r0                        
  01800c1c:  add.w r0, r3, r4, lsl #2          
  01800c20:  ldr.w r0, [r0, #0x210]            
  01800c24:  ldr r1, [r0]                      
  01800c26:  orr r1, r1, #0x20000000           
  01800c2a:  str r1, [r0]                      
  01800c2c:  ldrb.w r1, [r0, #0x3e]            
  01800c30:  ldrb.w r2, [r3, #0x29c]           
  01800c34:  ands r1, r2                       
  01800c36:  strb.w r1, [r0, #0x3e]            
  01800c3a:  pop {r4, pc}                      
  ; --- literal pool @0x00d2c (1 words) - OUTSIDE function bounds ---
  00d2c:  .word 0x00202044  ; RAM
  ; --- literal pool @0x00d5c (1 words) - OUTSIDE function bounds ---
  00d5c:  .word 0x00206838  ; RAM
```
