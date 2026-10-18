# func_0x0115c

| | |
|---|---|
| offset in file | `0x0115c` |
| vaddr (base 0x01800000) | `0x0180115c` |
 | code size | 60 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00206890 — RAM (r1)
- 0x40051000 - peripheral (r0)

## Calls (callees)

- 0x01802ac8 (bl, outside function list)
- 0x01802adc (bl, outside function list)
- 0x01802ae6 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  0180115c:  push {r2, r3, r4, r5, r6, lr}     
  0180115e:  mov r6, r0                        
  01801160:  movs r4, #0                       
  01801162:  movs r0, #1                       
  01801164:  bl #0x1802ac8                     -> 0x02ac8 (outside function list)
  01801168:  cbnz r0, #0x180116c               
  0180116a:  movs r4, #0xc                     
  0180116c:  ldr r0, [pc, #0xa0]               (peripheral)
  0180116e:  ldrh.w r0, [r0, #0xe8]            
  01801172:  ldr r1, [pc, #0xa0]               (RAM)
  01801174:  ubfx r0, r0, #4, #4               
  01801178:  ldrb r5, [r1, r0]                 
  0180117a:  ldrh r0, [r6]                     
  0180117c:  mov r1, sp                        
  0180117e:  bl #0x1802adc                     -> 0x02adc (outside function list)
  01801182:  strb.w r4, [sp, #3]               
  01801186:  strb.w r5, [sp, #4]               
  0180118a:  movs r2, #5                       
  0180118c:  mov r1, sp                        
  0180118e:  movs r0, #0xe                     
  01801190:  bl #0x1802ae6                     -> 0x02ae6 (outside function list)
  01801194:  mov r0, r4                        
  01801196:  pop {r2, r3, r4, r5, r6, pc}      
  ; --- literal pool @0x01210 (2 words) - OUTSIDE function bounds ---
  01210:  .word 0x40051000  ; peripheral
  01214:  .word 0x00206890  ; RAM
```
