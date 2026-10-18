# func_0x19fae

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080019fae) | `0x00019fae` |
| code size | 16 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x1a0f8 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  19fae:  push {r4, lr}                     
  19fb0:  adds r0, r0, r1                   
  19fb2:  lsls r2, r1, #0x1f                
  19fb4:  movs r3, #0x96                    
  19fb6:  movs r1, #0                       
  19fb8:  bl #0x1a0f8                       -> 0x1a0f8 (outside function list)
  19fbc:  pop {r4, pc}                      
```
