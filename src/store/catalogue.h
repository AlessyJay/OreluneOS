// Every app there is, from Flathub's and Ubuntu's lists. The same app from both is one App with two offers
#pragma once
#include "app.h"

namespace Catalogue
{
QList<App *> load(); // takes seconds: call it outside the window's thread, then move the apps there
QHash<QString, QString> packages(); // Ubuntu's packages on this computer, and their versions
}
