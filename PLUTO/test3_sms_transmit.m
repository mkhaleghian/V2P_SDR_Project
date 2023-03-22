% Connect to PlutoSDR
pluto = sdrtx('Pluto');

% Set up Bluetooth communication
bt = bluetooth(pluto.DeviceAddress, 1);
fopen(bt);

% Define message
message = 'Hello world';

% Convert message to bytes
message_bytes = uint8(message);

% Send message over Bluetooth using PlutoSDR
while(1)
    % Check if PlutoSDR is ready to transmit
    if ~isTransmitting(pluto)
        % Send message
        transmit(pluto, message_bytes);
        fwrite(bt, message_bytes);
        break;
    end
end

% Disconnect PlutoSDR and Bluetooth
disconnect(pluto);
fclose(bt);
