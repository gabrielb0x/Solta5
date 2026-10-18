# func_0x1e298

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08001e298) | `0x0001e298` |
| code size | 34 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40012400 - peripheral (r0)
- 0x40020000 - peripheral (r4)
- 0x5d000041 - peripheral (r2)

## Calls (callees)

- `func_0x1a5d4` (0x0001a5d4, bl)
- 0x2359c (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x1a31c` (bl @0x0001a340)


## Disassembly

```asm
  1e298:  push {r4, lr}                     
  1e29a:  bl #0x1a5d4                       -> func_0x1a5d4
  1e29e:  ldr r4, [pc, #0x20]               -> peripheral
  1e2a0:  ldr r2, [pc, #0x18]               -> peripheral
  1e2a2:  movs r1, #0                       
  1e2a4:  mov r0, r4                        
  1e2a6:  bl #0x2359c                       -> 0x2359c (outside function list)
  1e2aa:  movs r0, #1                       
  1e2ac:  str r0, [r4, #0x28]               
  1e2ae:  ldr r0, [pc, #0x14]               -> peripheral
  1e2b0:  ldr r1, [r0, #0x18]               
  1e2b2:  movs r2, #4                       
  1e2b4:  orrs r1, r2                       
  1e2b6:  str r1, [r0, #0x18]               
  1e2b8:  pop {r4, pc}                      
  ; --- literal pool @0x1e2bc (3 words) - OUTSIDE function bounds ---
  1e2bc:  .word 0x5d000041  ; peripheral
  1e2c0:  .word 0x40020000  ; peripheral
  1e2c4:  .word 0x40012400  ; peripheral
```
